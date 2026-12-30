"""Authenticated HLS gateway for the local university channel."""

import os
import re
from datetime import timedelta
from pathlib import Path
from uuid import UUID

import httpx
import jwt
from fastapi import APIRouter, HTTPException, Response
from fastapi.responses import FileResponse

from app.core.config import get_settings
from app.core.deps import ActiveUser, Db, get_active_user
from app.core.security import decode_access_token, utcnow
from app.db.models import User

router = APIRouter(prefix="/tv", tags=["television"])
default_data = Path(__file__).resolve().parents[2] / "var" / "tv-engine"
media = Path(os.getenv("TV_DATA_DIR", default_data)) / "media"
headers = {"Cache-Control": "private, no-store"}
playlists = {"master.m3u8", "360p.m3u8", "480p.m3u8", "720p.m3u8"}
segment_path = re.compile(r"/media/([a-f0-9-]{36})/(360p|480p|720p)/(seg_\d{5,}\.ts)")


def require_sample():
    if os.getenv("TV_SAMPLE") != "1":
        raise HTTPException(404)


@router.post("/playback")
async def playback(user: ActiveUser, response: Response):
    require_sample()
    settings = get_settings()
    ticket = jwt.encode(
        {
            "iss": settings.jwt_issuer,
            "sub": str(user.id),
            "type": "tv-sample",
            "exp": utcnow() + timedelta(minutes=15),
        },
        settings.jwt_secret,
        algorithm="HS256",
    )
    response.headers.update(headers)
    return {"path": f"/tv/master.m3u8?ticket={ticket}"}


async def authorize(db: Db, ticket: str):
    require_sample()
    try:
        claims = decode_access_token(ticket, get_settings())
        if claims.get("type") != "tv-sample":
            raise ValueError
        user_id = UUID(claims["sub"])
    except (jwt.InvalidTokenError, ValueError, KeyError) as exc:
        raise HTTPException(401) from exc
    user = await db.get(User, user_id)
    if user is None:
        raise HTTPException(401)
    await get_active_user(user)


async def engine_playlist(name: str) -> str:
    port = int(os.getenv("TV_PORT", "8090"))
    try:
        async with httpx.AsyncClient(timeout=3, trust_env=False) as client:
            response = await client.get(f"http://127.0.0.1:{port}/{name}")
            response.raise_for_status()
    except httpx.HTTPError as exc:
        raise HTTPException(503, "TV channel unavailable") from exc
    return response.text


@router.get("/{name}.m3u8")
async def playlist(name: str, db: Db, ticket: str):
    await authorize(db, ticket)
    filename = f"{name}.m3u8"
    if filename not in playlists:
        raise HTTPException(404)
    lines = []
    for line in (await engine_playlist(filename)).splitlines():
        if line and not line.startswith("#"):
            if line in playlists:
                line = f"{line}?ticket={ticket}"
            elif segment_path.fullmatch(line):
                line = f"{line.lstrip('/')}?ticket={ticket}"
            else:
                raise HTTPException(502, "Unexpected TV playlist entry")
        lines.append(line)
    return Response(
        "\n".join(lines) + "\n", media_type="application/vnd.apple.mpegurl", headers=headers
    )


@router.get("/media/{video_id}/{quality}/{filename}")
async def segment(video_id: UUID, quality: str, filename: str, db: Db, ticket: str):
    await authorize(db, ticket)
    if not segment_path.fullmatch(f"/media/{video_id}/{quality}/{filename}"):
        raise HTTPException(404)
    file = media / str(video_id) / quality / filename
    if not file.is_file():
        raise HTTPException(404)
    return FileResponse(file, media_type="video/mp2t", headers=headers)
