from app.core.config import get_settings
from app.core.security import create_access_token
from app.db.models import User

API = "/api/v1"


async def test_voice_note_upload_send_and_listened_state(client, db, tmp_path, monkeypatch):
    monkeypatch.setattr(get_settings(), "media_root", tmp_path)
    users = [
        User(phone=f"+98977661000{i}", role="student", status="active", handle=f"voice_{i}_user")
        for i in range(3)
    ]
    db.add_all(users)
    await db.commit()
    a, b, outsider = (
        {"Authorization": f"Bearer {create_access_token(u.id, u.role, get_settings())}"}
        for u in users
    )

    clip = ("voice-1.webm", b"\x1aE\xdf\xa3" + b"0" * 64, "audio/webm")
    meta = {"voice": "true", "duration": "3.5", "waveform": "0,12,31"}
    plain = await client.post(API + "/media", headers=a, files={"file": clip})
    assert plain.status_code == 415
    for bad in ({"waveform": "0,32"}, {"waveform": "x"}, {"duration": "0"}):
        response = await client.post(
            API + "/media", headers=a, files={"file": clip}, data={**meta, **bad}
        )
        assert response.status_code == 422, response.text
    uploaded = await client.post(API + "/media", headers=a, files={"file": clip}, data=meta)
    assert uploaded.status_code == 201, uploaded.text
    assert uploaded.json()["kind"] == "voice"
    assert uploaded.json()["duration"] == 3.5
    assert uploaded.json()["waveform"] == [0, 12, 31]
    media = uploaded.json()["id"]

    chat = (await client.post(API + "/conversations/dm", headers=a, json={"user_id": str(users[1].id)})).json()["id"]
    sent = await client.post(
        f"{API}/conversations/{chat}/messages",
        headers=a,
        json={"client_msg_id": "v1", "type": "voice", "attachment_ids": [media]},
    )
    assert sent.status_code == 201, sent.text

    async def listened(who):
        return (await client.get(f"{API}/media/{media}/metadata", headers=who)).json()["listened"]

    async def play(who):
        return await client.post(f"{API}/media/{media}/listened", headers=who)

    assert (await play(outsider)).status_code == 404
    # The sender playing their own note changes nothing.
    assert (await play(a)).json() == {"listened": False}
    assert not await listened(a) and not await listened(b)
    assert (await play(b)).json() == {"listened": True}
    assert (await play(b)).status_code == 200
    assert await listened(a) and await listened(b)
