from app.core.config import get_settings
from app.core.enums import AccountStatus, UserRole
from app.core.security import create_access_token
from app.db.models import Media, User


async def active_user(db, phone: str, name: str) -> User:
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


def auth(user: User) -> dict[str, str]:
    token = create_access_token(user.id, user.role, get_settings())
    return {"Authorization": f"Bearer {token}"}


async def add_media(db, owner: User, kind: str, mime: str, name: str) -> Media:
    media = Media(
        owner_id=owner.id,
        kind=kind,
        mime=mime,
        size=10,
        path=f"{owner.id}/{name}",
        original_name=name,
        sha256="0" * 64,
        status="ready",
    )
    db.add(media)
    await db.commit()
    await db.refresh(media)
    return media


async def send(client, headers, chat, client_id, *, body=None, kind="text", media=()):
    response = await client.post(
        f"/api/v1/conversations/{chat}/messages",
        headers=headers,
        json={
            "client_msg_id": client_id,
            "type": kind,
            "body": body,
            "attachment_ids": [str(item.id) for item in media],
        },
    )
    assert response.status_code == 201, response.text
    return response.json()


async def test_summary_and_galleries(client, db):
    alice = await active_user(db, "+989111111111", "Alice")
    bob = await active_user(db, "+989222222222", "Bob")
    headers = auth(alice)
    chat = (
        await client.post(
            "/api/v1/conversations/dm", headers=headers, json={"user_id": str(bob.id)}
        )
    ).json()["id"]

    photos = [await add_media(db, alice, "image", "image/png", f"p{i}.png") for i in range(3)]
    video = await add_media(db, alice, "video", "video/mp4", "clip.mp4")
    gif = await add_media(db, alice, "gif", "image/gif", "fun.gif")
    song = await add_media(db, alice, "audio", "audio/mpeg", "song.mp3")
    voice = await add_media(db, alice, "voice", "audio/ogg", "note.ogg")
    pdf = await add_media(db, alice, "document", "application/pdf", "notes.pdf")
    blob = await add_media(db, alice, "file", "application/octet-stream", "data.bin")
    sticker = await add_media(db, alice, "image", "image/webp", "sticker.webp")

    await send(client, headers, chat, "m1", kind="album", media=photos)
    await send(client, headers, chat, "m2", kind="video", media=[video])
    await send(client, headers, chat, "m3", kind="animation", media=[gif])
    await send(client, headers, chat, "m4", kind="audio", media=[song])
    await send(client, headers, chat, "m5", kind="voice", media=[voice])
    await send(client, headers, chat, "m6", kind="file", media=[pdf])
    await send(client, headers, chat, "m7", kind="file", media=[blob])
    await send(client, headers, chat, "m8", kind="sticker", media=[sticker])
    await send(client, headers, chat, "m9", body="see https://example.com/a, and www.test.org/b.")
    await send(client, headers, chat, "m10", body="no link here")
    await send(client, headers, chat, "m11", body="again https://example.com/a")

    summary = await client.get(
        f"/api/v1/conversations/{chat}/shared-media/summary", headers=headers
    )
    assert summary.status_code == 200
    assert summary.json() == {
        "photos": 3,  # the sticker's image is not a shared photo
        "videos": 1,
        "files": 2,
        "audio": 1,  # voice notes are not music
        "links": 3,
        "gifs": 1,
    }

    photos_page = (
        await client.get(
            f"/api/v1/conversations/{chat}/shared-media", headers=headers, params={"kind": "photos"}
        )
    ).json()
    assert {item["media"]["id"] for item in photos_page["items"]} == {str(p.id) for p in photos}

    # The peer sees the same chat.
    bob_summary = await client.get(
        f"/api/v1/conversations/{chat}/shared-media/summary", headers=auth(bob)
    )
    assert bob_summary.json() == summary.json()


async def test_deleted_messages_are_not_counted(client, db):
    alice = await active_user(db, "+989111111112", "Alice")
    bob = await active_user(db, "+989222222223", "Bob")
    headers = auth(alice)
    chat = (
        await client.post(
            "/api/v1/conversations/dm", headers=headers, json={"user_id": str(bob.id)}
        )
    ).json()["id"]
    image = await add_media(db, alice, "image", "image/png", "keep.png")
    gone = await add_media(db, alice, "image", "image/png", "gone.png")
    pic = await send(client, headers, chat, "k1", kind="image", media=[image])
    removed = await send(client, headers, chat, "k2", kind="image", media=[gone])
    deleted = await client.delete(f"/api/v1/messages/{removed['id']}", headers=headers)
    assert deleted.status_code == 204

    summary = (
        await client.get(f"/api/v1/conversations/{chat}/shared-media/summary", headers=headers)
    ).json()
    assert summary["photos"] == 1
    listing = (
        await client.get(
            f"/api/v1/conversations/{chat}/shared-media", headers=headers, params={"kind": "photos"}
        )
    ).json()
    assert [item["message_id"] for item in listing["items"]] == [pic["id"]]


async def test_media_gallery_pages_newest_first_without_losing_album_items(client, db):
    alice = await active_user(db, "+989111111113", "Alice")
    bob = await active_user(db, "+989222222224", "Bob")
    headers = auth(alice)
    chat = (
        await client.post(
            "/api/v1/conversations/dm", headers=headers, json={"user_id": str(bob.id)}
        )
    ).json()["id"]
    album = [await add_media(db, alice, "image", "image/png", f"a{i}.png") for i in range(3)]
    single = [await add_media(db, alice, "image", "image/png", f"s{i}.png") for i in range(2)]
    await send(client, headers, chat, "a1", kind="album", media=album)
    for index, item in enumerate(single):
        await send(client, headers, chat, f"s{index}", kind="image", media=[item])

    seen: list[str] = []
    cursor = None
    pages = 0
    while True:
        params = {"kind": "photos", "limit": 2}
        if cursor:
            params["before"] = cursor
        response = await client.get(
            f"/api/v1/conversations/{chat}/shared-media", headers=headers, params=params
        )
        assert response.status_code == 200
        body = response.json()
        seen.extend(item["media"]["id"] for item in body["items"])
        pages += 1
        cursor = body["next_cursor"]
        if not cursor:
            break

    # Newest message first; inside the album the original order is kept.
    expected = [str(single[1].id), str(single[0].id)] + [str(item.id) for item in album]
    assert seen == expected
    assert pages == 3


async def test_links_gallery_returns_each_link_with_its_message(client, db):
    alice = await active_user(db, "+989111111114", "Alice")
    bob = await active_user(db, "+989222222225", "Bob")
    headers = auth(alice)
    chat = (
        await client.post(
            "/api/v1/conversations/dm", headers=headers, json={"user_id": str(bob.id)}
        )
    ).json()["id"]
    await send(client, headers, chat, "l1", body="docs: https://example.com/docs.")
    await send(
        client, headers, chat, "l2", body="two (https://a.example/x) and https://b.example/y"
    )

    page = (
        await client.get(
            f"/api/v1/conversations/{chat}/shared-media",
            headers=headers,
            params={"kind": "links", "limit": 2},
        )
    ).json()
    assert [item["url"] for item in page["items"]] == [
        "https://a.example/x",
        "https://b.example/y",
    ]
    assert page["next_cursor"] is not None
    assert page["items"][0]["text"].startswith("two (")

    rest = (
        await client.get(
            f"/api/v1/conversations/{chat}/shared-media",
            headers=headers,
            params={"kind": "links", "before": page["next_cursor"]},
        )
    ).json()
    assert [item["url"] for item in rest["items"]] == ["https://example.com/docs"]
    assert rest["next_cursor"] is None


async def test_non_members_and_bad_input_are_rejected(client, db):
    alice = await active_user(db, "+989111111115", "Alice")
    bob = await active_user(db, "+989222222226", "Bob")
    carol = await active_user(db, "+989333333333", "Carol")
    headers = auth(alice)
    chat = (
        await client.post(
            "/api/v1/conversations/dm", headers=headers, json={"user_id": str(bob.id)}
        )
    ).json()["id"]
    url = f"/api/v1/conversations/{chat}/shared-media"

    assert (await client.get(f"{url}/summary", headers=auth(carol))).status_code == 404
    assert (
        await client.get(url, headers=auth(carol), params={"kind": "photos"})
    ).status_code == 404
    assert (await client.get(url, headers=headers, params={"kind": "stickers"})).status_code == 422
    bad_cursor = await client.get(url, headers=headers, params={"kind": "photos", "before": "x"})
    assert bad_cursor.status_code == 422
    assert (await client.get(f"{url}/summary")).status_code in {401, 403}
