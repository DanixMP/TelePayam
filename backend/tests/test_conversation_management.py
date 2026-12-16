from uuid import UUID

from sqlalchemy import func, select

from app.core.config import get_settings
from app.core.enums import AccountStatus, UserRole
from app.core.security import create_access_token
from app.db.models import DmPair, Message, User


async def active_student(db, phone: str, name: str) -> User:
    user = User(
        phone=phone,
        role=UserRole.STUDENT.value,
        status=AccountStatus.ACTIVE.value,
        first_name=name,
        last_name="Student",
        handle=name.lower() + "_student",
    )
    db.add(user)
    await db.commit()
    await db.refresh(user)
    return user


def auth_headers(user: User) -> dict[str, str]:
    token = create_access_token(user.id, user.role, get_settings())
    return {"Authorization": f"Bearer {token}"}


async def open_dm(client, sender: User, recipient: User) -> str:
    response = await client.post(
        "/api/v1/conversations/dm",
        headers=auth_headers(sender),
        json={"user_id": str(recipient.id)},
    )
    assert response.status_code == 201
    return response.json()["id"]


async def test_archive_is_per_member(client, db):
    sender = await active_student(db, "+989570000001", "Sender")
    recipient = await active_student(db, "+989570000002", "Recipient")
    conversation_id = await open_dm(client, sender, recipient)

    archived = await client.patch(
        f"/api/v1/conversations/{conversation_id}/archive",
        headers=auth_headers(sender),
        json={"archive": True},
    )
    assert archived.status_code == 200
    assert archived.json()["archived_at"] is not None

    sender_list = await client.get(
        "/api/v1/conversations", headers=auth_headers(sender)
    )
    recipient_list = await client.get(
        "/api/v1/conversations", headers=auth_headers(recipient)
    )
    sender_chat = next(item for item in sender_list.json() if item["id"] == conversation_id)
    recipient_chat = next(
        item for item in recipient_list.json() if item["id"] == conversation_id
    )
    assert sender_chat["archived_at"] is not None
    assert recipient_chat["archived_at"] is None

    restored = await client.patch(
        f"/api/v1/conversations/{conversation_id}/archive",
        headers=auth_headers(sender),
        json={"archive": False},
    )
    assert restored.status_code == 200
    assert restored.json()["archived_at"] is None

    already_restored = await client.patch(
        f"/api/v1/conversations/{conversation_id}/archive",
        headers=auth_headers(sender),
        json={"archive": False},
    )
    assert already_restored.status_code == 409


async def test_clear_history_deletes_messages(client, db):
    sender = await active_student(db, "+989570000003", "Sender")
    recipient = await active_student(db, "+989570000004", "Recipient")
    conversation_id = await open_dm(client, sender, recipient)

    sent = await client.post(
        f"/api/v1/conversations/{conversation_id}/messages",
        headers=auth_headers(sender),
        json={"client_msg_id": "clear-1", "type": "text", "body": "hello"},
    )
    assert sent.status_code == 201

    cleared = await client.post(
        f"/api/v1/conversations/{conversation_id}/clear-history",
        headers=auth_headers(sender),
        json={"confirm": True},
    )
    assert cleared.status_code == 204

    remaining = await db.scalar(
        select(func.count())
        .select_from(Message)
        .where(Message.conversation_id == UUID(conversation_id))
    )
    assert remaining == 0


async def test_either_participant_can_delete_a_dm(client, db):
    sender = await active_student(db, "+989570000005", "Sender")
    recipient = await active_student(db, "+989570000006", "Recipient")
    conversation_id = await open_dm(client, sender, recipient)
    conversation_uuid = UUID(conversation_id)

    deleted = await client.delete(
        f"/api/v1/conversations/{conversation_id}",
        headers=auth_headers(recipient),
    )
    assert deleted.status_code == 204

    pair = await db.scalar(
        select(func.count())
        .select_from(DmPair)
        .where(DmPair.conversation_id == conversation_uuid)
    )
    assert pair == 0
    assert (
        await db.scalar(
            select(func.count())
            .select_from(Message)
            .where(Message.conversation_id == conversation_uuid)
        )
        == 0
    )


class FakeSocket:
    """Collects realtime events the way a connected device would receive them."""

    def __init__(self):
        self.events = []

    async def send_json(self, event):
        self.events.append(event)

    async def close(self):
        pass


async def set_pin(client, user, conversation_id, pin):
    return await client.patch(
        f"/api/v1/conversations/{conversation_id}/pin",
        headers=auth_headers(user),
        json={"pin": pin},
    )


async def list_ids(client, user):
    response = await client.get("/api/v1/conversations", headers=auth_headers(user))
    assert response.status_code == 200
    return [item["id"] for item in response.json()], {
        item["id"]: item for item in response.json()
    }


async def test_pin_is_per_member_and_floats_to_top(client, db):
    me = await active_student(db, "+989570000011", "Me")
    first = await active_student(db, "+989570000012", "First")
    second = await active_student(db, "+989570000013", "Second")
    await open_dm(client, me, first)
    await open_dm(client, me, second)

    initial, _ = await list_ids(client, me)
    assert len(initial) == 2
    # Pin whichever chat would otherwise be listed last.
    older, newer = initial[-1], initial[0]

    pinned = await set_pin(client, me, older, True)
    assert pinned.status_code == 200
    assert pinned.json()["pinned_at"] is not None

    ids, by_id = await list_ids(client, me)
    assert ids[0] == older
    assert by_id[older]["pinned_at"] is not None
    assert by_id[newer]["pinned_at"] is None

    # The other participant is unaffected.
    _, other_by_id = await list_ids(client, first)
    assert all(item["pinned_at"] is None for item in other_by_id.values())

    # Repeating a request is a harmless no-op.
    again = await set_pin(client, me, older, True)
    assert again.status_code == 200
    assert again.json()["pinned_at"] == pinned.json()["pinned_at"]

    unpinned = await set_pin(client, me, older, False)
    assert unpinned.status_code == 200
    assert unpinned.json()["pinned_at"] is None
    assert (await set_pin(client, me, older, False)).status_code == 200
    ids, _ = await list_ids(client, me)
    assert ids == initial


async def test_pin_limit_and_membership(client, db):
    from app.modules.conversations.router import MAX_PINNED_CONVERSATIONS

    me = await active_student(db, "+989570000014", "Pinner")
    conversation_ids = []
    for index in range(MAX_PINNED_CONVERSATIONS + 1):
        peer = await active_student(db, f"+98957000002{index}", f"Peer{index}")
        conversation_ids.append(await open_dm(client, me, peer))

    for conversation_id in conversation_ids[:MAX_PINNED_CONVERSATIONS]:
        assert (await set_pin(client, me, conversation_id, True)).status_code == 200

    over_limit = await set_pin(client, me, conversation_ids[-1], True)
    assert over_limit.status_code == 409
    assert over_limit.json()["error"]["code"] == "pin_limit_reached"

    # Re-pinning something already pinned does not count against the limit.
    assert (await set_pin(client, me, conversation_ids[0], True)).status_code == 200

    stranger = await active_student(db, "+989570000015", "Stranger")
    forbidden = await set_pin(client, stranger, conversation_ids[0], True)
    assert forbidden.status_code == 404


async def test_archiving_unpins_and_archived_cannot_be_pinned(client, db):
    me = await active_student(db, "+989570000016", "Keeper")
    peer = await active_student(db, "+989570000017", "Peer")
    conversation_id = await open_dm(client, me, peer)

    assert (await set_pin(client, me, conversation_id, True)).status_code == 200
    archived = await client.patch(
        f"/api/v1/conversations/{conversation_id}/archive",
        headers=auth_headers(me),
        json={"archive": True},
    )
    assert archived.status_code == 200
    assert archived.json()["archived_at"] is not None
    assert archived.json()["pinned_at"] is None

    blocked = await set_pin(client, me, conversation_id, True)
    assert blocked.status_code == 409
    assert blocked.json()["error"]["code"] == "archived_cannot_pin"

    restored = await client.patch(
        f"/api/v1/conversations/{conversation_id}/archive",
        headers=auth_headers(me),
        json={"archive": False},
    )
    assert restored.status_code == 200
    assert (await set_pin(client, me, conversation_id, True)).status_code == 200


async def test_state_changes_reach_the_members_other_devices(client, db):
    from app.modules.realtime.manager import manager

    me = await active_student(db, "+989570000018", "Sync")
    peer = await active_student(db, "+989570000019", "Peer")
    conversation_id = await open_dm(client, me, peer)
    my_device, peer_device = FakeSocket(), FakeSocket()
    manager._connections[me.id].add(my_device)
    manager._connections[peer.id].add(peer_device)
    try:
        assert (await set_pin(client, me, conversation_id, True)).status_code == 200
        pin_event = my_device.events[-1]
        assert pin_event["type"] == "conv.member_state"
        assert pin_event["data"]["conversation_id"] == conversation_id
        assert pin_event["data"]["pinned_at"] is not None
        assert pin_event["data"]["archived_at"] is None
        assert peer_device.events == []  # per-member state stays private

        await client.patch(
            f"/api/v1/conversations/{conversation_id}/archive",
            headers=auth_headers(me),
            json={"archive": True},
        )
        archive_event = my_device.events[-1]
        assert archive_event["data"]["archived_at"] is not None
        assert archive_event["data"]["pinned_at"] is None

        deleted = await client.delete(
            f"/api/v1/conversations/{conversation_id}", headers=auth_headers(me)
        )
        assert deleted.status_code == 204
        for device in (my_device, peer_device):
            assert device.events[-1] == {
                "type": "conv.deleted",
                "data": {"conversation_id": conversation_id},
            }
    finally:
        manager._connections.pop(me.id, None)
        manager._connections.pop(peer.id, None)

    for user in (me, peer):
        ids, _ = await list_ids(client, user)
        assert conversation_id not in ids
