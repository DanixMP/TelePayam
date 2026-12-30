from urllib.parse import urljoin
from uuid import UUID, uuid4

from app.core.config import get_settings
from app.core.enums import AccountStatus, UserRole
from app.core.security import create_access_token
from app.db.models import TvChannel, TvVideo, User
from app.modules import television


async def test_playback_requires_active_account(client, db, monkeypatch, tmp_path):
    monkeypatch.setenv("TV_SAMPLE", "1")
    monkeypatch.setattr(television, "media", tmp_path)
    video_id = "aaaaaaaa-aaaa-4aaa-aaaa-aaaaaaaaaaaa"
    segment = f"media/{video_id}/360p/seg_00000.ts"

    db.add(TvChannel(slug="main", title="TV", description="", epoch_ms=0))
    db.add(TvVideo(id=UUID(video_id), title="test", category="test", duration=10, created_at=0))
    await db.commit()

    async def engine(channel, name):
        if name == "master.m3u8":
            return "#EXTM3U\n360p.m3u8\n"
        assert name == "360p.m3u8"
        return f"#EXTM3U\n#EXT-X-DISCONTINUITY\n/{segment}\n"

    monkeypatch.setattr(television, "render", engine)
    file = tmp_path / video_id / "360p" / "seg_00000.ts"
    file.parent.mkdir(parents=True)
    file.write_bytes(b"sample")
    user = User(
        phone="+989123456789",
        role=UserRole.PROFESSOR.value,
        status=AccountStatus.PENDING_APPROVAL.value,
    )
    db.add(user)
    await db.commit()
    token = create_access_token(user.id, user.role, get_settings())
    headers = {"Authorization": f"Bearer {token}"}
    endpoint = "/api/v1/tv/playback"
    assert (await client.post(endpoint)).status_code == 401
    assert (await client.post(endpoint, headers=headers)).status_code == 403
    user.status = AccountStatus.ACTIVE.value
    await db.commit()
    response = await client.post(endpoint, headers=headers)
    assert response.status_code == 200
    path = "/api/v1" + response.json()["path"]
    master = await client.get(path)
    assert master.status_code == 200
    variant = urljoin(path, master.text.splitlines()[-1])
    playlist = await client.get(variant)
    assert playlist.status_code == 200
    assert "#EXT-X-DISCONTINUITY\n" in playlist.text
    url = urljoin(variant, playlist.text.splitlines()[-1])
    assert (await client.get(url)).content == b"sample"
    assert (await client.get(url.split("?")[0] + "?ticket=" + token)).status_code == 401
    user.status = AccountStatus.SUSPENDED.value
    await db.commit()
    assert (await client.get(url)).status_code == 403
    assert (await client.get(path)).status_code == 403


async def test_programming_permissions_and_persistence(client, db, monkeypatch):
    monkeypatch.setenv("TV_SAMPLE", "1")
    video_id = uuid4()
    db.add(TvChannel(slug="main", title="TV", description="", epoch_ms=0))
    db.add(TvVideo(id=video_id, title="test", category="test", duration=10, created_at=0))
    admin = User(phone="+989111111111", role="admin", status="active")
    student = User(phone="+989222222222", role="student", status="active")
    db.add_all([admin, student])
    await db.commit()

    def auth(user):
        token = create_access_token(user.id, user.role, get_settings())
        return {"Authorization": f"Bearer {token}"}

    async def engine(channel, name):
        if name == "anchors":
            return {"epoch_ms": 1000, "seq_offset": 20, "disc_offset": 1}
        return channel

    monkeypatch.setattr(television, "render", engine)
    path = "/api/v1/tv/channels/main/programming"
    program = {"video_id": str(video_id), "start_ms": 9000}
    payload = {"items": [str(video_id)], "programs": [program]}
    assert (await client.put(path, json=payload, headers=auth(student))).status_code == 403
    invalid = {**payload, "programs": [program, program]}
    assert (await client.put(path, json=invalid, headers=auth(admin))).status_code == 422
    unknown = {**payload, "items": [str(uuid4())]}
    assert (await client.put(path, json=unknown, headers=auth(admin))).status_code == 422
    assert (await client.put(path, json=payload, headers=auth(admin))).json() == {"updated": True}
    assert (await client.put(path, json=payload, headers=auth(admin))).json() == {"updated": False}
    home = await client.get("/api/v1/tv/home", headers=auth(student))
    assert home.json()["items"] == payload["items"]
    assert home.json()["programs"][0]["start_ms"] == program["start_ms"]
    assert home.json()["seq_offset"] == 20
    assert (await client.get("/api/v1/tv/videos")).status_code == 401
    assert (await client.get("/api/v1/tv/channels/main/schedule")).status_code == 401
    monkeypatch.delenv("TV_SAMPLE")
    assert (await client.get("/api/v1/tv/home", headers=auth(student))).status_code == 404
