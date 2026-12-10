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
