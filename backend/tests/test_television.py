from urllib.parse import urljoin

from app.core.config import get_settings
from app.core.enums import AccountStatus, UserRole
from app.core.security import create_access_token
from app.db.models import User
from app.modules import television


async def test_playback_requires_active_account(client, db, monkeypatch, tmp_path):
    monkeypatch.setenv("TV_SAMPLE", "1")
    monkeypatch.setattr(television, "sample", tmp_path)
    monkeypatch.setattr(television.time, "time", lambda: 1_800_000_004)
    (tmp_path / "sample.m3u8").touch()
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
    playlist = await client.get(path)
    assert playlist.status_code == 200
    assert "#EXT-X-DISCONTINUITY\n" in playlist.text
    segment = next(line for line in playlist.text.splitlines() if not line.startswith("#"))
    (tmp_path / segment.split("?")[0]).write_bytes(b"sample")
    url = urljoin(path, segment)
    assert (await client.get(url)).content == b"sample"
    assert (await client.get(url.split("?")[0] + "?ticket=" + token)).status_code == 401
    user.status = AccountStatus.SUSPENDED.value
    await db.commit()
    assert (await client.get(url)).status_code == 403
    assert (await client.get(path)).status_code == 403
