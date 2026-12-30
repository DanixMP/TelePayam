from urllib.parse import urljoin

from app.core.config import get_settings
from app.core.enums import AccountStatus, UserRole
from app.core.security import create_access_token
from app.db.models import User
from app.modules import television


async def test_playback_requires_active_account(client, db, monkeypatch, tmp_path):
    monkeypatch.setenv("TV_SAMPLE", "1")
    monkeypatch.setattr(television, "media", tmp_path)
    video_id = "aaaaaaaa-aaaa-4aaa-aaaa-aaaaaaaaaaaa"
    segment = f"media/{video_id}/360p/seg_00000.ts"

    async def engine(name):
        if name == "master.m3u8":
            return "#EXTM3U\n360p.m3u8\n"
        assert name == "360p.m3u8"
        return f"#EXTM3U\n#EXT-X-DISCONTINUITY\n/{segment}\n"

    monkeypatch.setattr(television, "engine_playlist", engine)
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
