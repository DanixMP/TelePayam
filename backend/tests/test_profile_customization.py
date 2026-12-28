import asyncio
import json
from contextlib import asynccontextmanager

import pytest

from app.core.config import get_settings
from app.core.security import create_access_token, utcnow
from app.db.models import Media, User
from app.main import app
from app.modules.stickers.builtin import ASSET_DIR

API = "/api/v1"


def auth(user):
    return {"Authorization": f"Bearer {create_access_token(user.id, user.role, get_settings())}"}


@pytest.fixture
async def people(db):
    users = [
        User(phone=f"+98933400000{i}", role="student", status="active", handle=handle)
        for i, handle in enumerate(("mina_example", "sara_example", "outsider"))
    ]
    users[0].last_seen = utcnow()
    db.add_all(users)
    await db.commit()
    return users


async def open_dm(client, viewer, peer):
    response = await client.post(
        f"{API}/conversations/dm", headers=auth(viewer), json={"user_id": str(peer.id)}
    )
    assert response.status_code == 201, response.text
    return response.json()["id"]


async def test_legacy_avatar_banner_and_birthday_privacy(client, people, tmp_path, monkeypatch):
    monkeypatch.setattr(get_settings(), "media_root", tmp_path)
    owner, peer, outsider = people
    png = (ASSET_DIR / "book.png").read_bytes()

    async def upload(name):
        response = await client.post(
            f"{API}/media", headers=auth(owner), files={"file": (name, png, "image/png")}
        )
        assert response.status_code == 201, response.text
        return response.json()["id"]

    me = f"{API}/users/me"
    avatar = await upload("avatar.png")
    photo = await upload("gallery.png")
    banner = await upload("banner.png")
    saved = await client.patch(me, headers=auth(owner), json={"avatar_id": avatar})
    assert saved.json()["profile_photo_ids"] == [avatar]
    assert saved.json()["share_birthday"] is False

    assert (await client.put(f"{me}/photos/{photo}", headers=auth(peer))).status_code == 422
    added = await client.put(f"{me}/photos/{photo}", headers=auth(owner))
    assert added.json()["profile_photo_ids"] == [avatar, photo]
    updated = await client.patch(
        me, headers=auth(owner), json={"banner_preset": "garden", "birthday": "2000-02-29"}
    )
    assert updated.json()["birthday"] == "2000-02-29"

    chat_id = await open_dm(client, peer, owner)
    profile = f"{API}/conversations/{chat_id}/peer-profile"
    assert (await client.get(profile, headers=auth(outsider))).status_code == 404
    public = (await client.get(profile, headers=auth(peer))).json()
    assert public["banner_preset"] == "garden"
    assert public["birthday"] is None
    assert public["profile_photo_ids"] == [avatar, photo]

    invalid = await client.patch(
        me, headers=auth(owner), json={"banner_preset": "garden", "banner_media_id": banner}
    )
    assert invalid.status_code == 422
    updated = await client.patch(
        me, headers=auth(owner), json={"banner_media_id": banner, "share_birthday": True}
    )
    assert updated.json()["banner_preset"] is None
    public = (await client.get(profile, headers=auth(peer))).json()
    assert public["banner_media_id"] == banner
    assert public["birthday"] == {"month": 2, "day": 29}
    for media_id in (avatar, photo, banner):
        response = await client.get(f"{API}/media/{media_id}", headers=auth(peer))
        assert response.content == png
        assert response.headers["cache-control"] == "private, no-store"

    assert (
        await client.patch(
            me, headers=auth(owner), json={"share_profile_media": False, "share_birthday": False}
        )
    ).status_code == 200
    public = (await client.get(profile, headers=auth(peer))).json()
    assert public["avatar_id"] == avatar
    assert public["profile_photo_ids"] == [avatar]
    assert public["banner_media_id"] is public["banner_preset"] is public["birthday"] is None
    for media_id in (photo, banner):
        for suffix in ("", "/metadata"):
            url = f"{API}/media/{media_id}{suffix}"
            assert (await client.get(url, headers=auth(peer))).status_code == 404
            assert (await client.get(url, headers=auth(owner))).status_code == 200
    assert (await client.get(f"{API}/media/{avatar}", headers=auth(peer))).status_code == 200

    promoted = await client.put(f"{me}/photos/{photo}/primary", headers=auth(owner))
    assert promoted.json()["profile_photo_ids"] == [photo, avatar]
    removed = await client.delete(f"{me}/photos/{photo}", headers=auth(owner))
    assert removed.json()["avatar_id"] == avatar
    assert removed.json()["profile_photo_ids"] == [avatar]


async def test_pixel_banner_saved_validated_and_shared(client, people):
    owner, peer, _ = people
    me = f"{API}/users/me"
    chat_id = await open_dm(client, peer, owner)
    profile = f"{API}/conversations/{chat_id}/peer-profile"
    pixels = "0123456789abcdef" * 16

    saved = await client.patch(me, headers=auth(owner), json={"banner_pixels": pixels})
    assert saved.status_code == 200, saved.text
    assert saved.json()["banner_pixels"] == pixels
    assert saved.json()["banner_preset"] is None
    assert saved.json()["banner_media_id"] is None
    assert (await client.get(profile, headers=auth(peer))).json()["banner_pixels"] == pixels

    for invalid in ("", "abc", "g" * 256, "A" * 256, pixels + "0"):
        response = await client.patch(me, headers=auth(owner), json={"banner_pixels": invalid})
        assert response.status_code == 422, invalid

    conflict = await client.patch(
        me,
        headers=auth(owner),
        json={"banner_preset": "sunset", "banner_pixels": pixels},
    )
    assert conflict.status_code == 422
    assert (await client.get(me, headers=auth(owner))).json()["banner_pixels"] == pixels

    preset = await client.patch(me, headers=auth(owner), json={"banner_preset": "sunset"})
    assert preset.status_code == 200
    assert preset.json()["banner_preset"] == "sunset"
    assert preset.json()["banner_pixels"] is None
    public = (await client.get(profile, headers=auth(peer))).json()
    assert public["banner_preset"] == "sunset"
    assert public["banner_pixels"] is None

    await client.patch(me, headers=auth(owner), json={"banner_pixels": pixels})
    hidden = await client.patch(
        me, headers=auth(owner), json={"share_profile_media": False}
    )
    assert hidden.status_code == 200
    public = (await client.get(profile, headers=auth(peer))).json()
    assert public["banner_pixels"] is public["banner_preset"] is public["banner_media_id"] is None

    cleared = await client.patch(
        me,
        headers=auth(owner),
        json={"banner_media_id": None, "banner_preset": None, "banner_pixels": None},
    )
    assert cleared.status_code == 200
    assert (
        cleared.json()["banner_pixels"]
        is cleared.json()["banner_preset"]
        is cleared.json()["banner_media_id"]
        is None
    )


async def test_concurrent_gallery_uploads_respect_limit(client, db, people):
    owner = people[0]
    photos = [
        Media(
            owner_id=owner.id,
            kind="image",
            mime="image/png",
            size=100,
            path=f"unused/{index}.png",
            sha256="0" * 64,
            status="ready",
        )
        for index in range(21)
    ]
    db.add_all(photos)
    await db.flush()
    # Simulate a row created by the older app with only an avatar.
    owner.avatar_id = photos[0].id
    await db.commit()
    url = f"{API}/users/me/photos"

    for photo in photos[1:19]:
        assert (await client.put(f"{url}/{photo.id}", headers=auth(owner))).status_code == 200
    results = await asyncio.gather(
        *(client.put(f"{url}/{photo.id}", headers=auth(owner)) for photo in photos[19:])
    )
    assert sorted(response.status_code for response in results) == [200, 409]
    current = (await client.get(f"{API}/users/me", headers=auth(owner))).json()
    assert len(set(current["profile_photo_ids"])) == 20
    assert current["profile_photo_ids"][0] == str(owner.avatar_id)
    duplicate = await client.put(f"{url}/{owner.avatar_id}", headers=auth(owner))
    assert duplicate.json()["profile_photo_ids"] == current["profile_photo_ids"]


@asynccontextmanager
async def websocket(user):
    incoming, outgoing = asyncio.Queue(), asyncio.Queue()

    async def receive():
        return await asyncio.wait_for(outgoing.get(), timeout=5)

    async def receive_json():
        event = await receive()
        assert event["type"] == "websocket.send", event
        return json.loads(event["text"])

    incoming.put_nowait({"type": "websocket.connect"})
    task = asyncio.create_task(
        app(
            {
                "type": "websocket",
                "scheme": "ws",
                "path": "/ws",
                "query_string": b"",
                "headers": [(b"authorization", auth(user)["Authorization"].encode())],
            },
            incoming.get,
            outgoing.put,
        )
    )
    try:
        assert (await receive())["type"] == "websocket.accept"
        yield receive_json
    finally:
        incoming.put_nowait({"type": "websocket.disconnect", "code": 1000})
        await asyncio.wait_for(task, timeout=5)


async def test_hidden_presence_redacted_in_http_and_websocket(client, people):
    owner, peer, _ = people
    owner_id = str(owner.id)
    chat = f"{API}/conversations/{await open_dm(client, peer, owner)}"
    me = f"{API}/users/me"

    async with websocket(peer) as receive_peer:
        snapshot = await receive_peer()
        assert snapshot["type"] == "presence.snapshot"
        assert snapshot["data"]["users"][0]["last_seen"] is not None
        async with websocket(owner) as receive_owner:
            assert (await receive_owner())["type"] == "presence.snapshot"
            online = await receive_peer()
            assert online["type"] == "presence.update"
            assert online["data"]["user"] == owner_id
            assert online["data"]["is_online"] is True
            assert (
                await client.patch(me, headers=auth(owner), json={"hide_presence": True})
            ).status_code == 200
            recently = "1970-01-01T00:00:01Z"
            assert await receive_peer() == {
                "type": "presence.update",
                "data": {"user": owner_id, "is_online": False, "last_seen": "1970-01-01T00:00:01+00:00"},
            }
            inbox = (await client.get(f"{API}/conversations", headers=auth(peer))).json()
            assert inbox[0]["peer_is_online"] is False and inbox[0]["peer_last_seen"] == recently
            members = (await client.get(f"{chat}/members", headers=auth(peer))).json()
            member = next(item["user"] for item in members if item["user"]["id"] == owner_id)
            assert member["is_online"] is False and member["last_seen"] == recently
            for url in (f"{chat}/peer-profile", f"{API}/resolve/{owner.handle}"):
                hidden = (await client.get(url, headers=auth(peer))).json()
                assert hidden["is_online"] is False and hidden["last_seen"] == recently
            found = (
                await client.get(f"{API}/search", params={"q": owner.handle}, headers=auth(peer))
            ).json()[0]
            assert found["is_online"] is False and found["last_seen"] == recently

    async with websocket(owner) as receive_owner:
        assert (await receive_owner())["type"] == "presence.snapshot"
        async with websocket(peer) as receive_peer:
            assert await receive_peer() == {
                "type": "presence.snapshot",
                "data": {"users": [{"id": owner_id, "is_online": False, "last_seen": "1970-01-01T00:00:01+00:00"}]},
            }
            assert (
                await client.patch(me, headers=auth(owner), json={"hide_presence": False})
            ).status_code == 200
            shown = await receive_peer()
            assert shown["type"] == "presence.update"
            assert shown["data"]["is_online"] is True
            assert shown["data"]["last_seen"] is not None


def test_hidden_last_seen_is_only_a_range():
    from datetime import timedelta

    from app.modules.users import profile

    for days, marker in (
        (1, profile.SEEN_RECENTLY),
        (5, profile.SEEN_WITHIN_WEEK),
        (20, profile.SEEN_WITHIN_MONTH),
        (60, profile.SEEN_LONG_AGO),
    ):
        assert profile.approximate_last_seen(utcnow() - timedelta(days=days)) == marker
    assert profile.approximate_last_seen(None) == profile.SEEN_LONG_AGO
