"""Opt-in local HLS playback experiment for one prerecorded channel."""

import os
import time
from datetime import timedelta
from pathlib import Path
from uuid import UUID

import jwt
from fastapi import APIRouter, HTTPException, Response
from fastapi.responses import FileResponse

from app.core.config import get_settings
from app.core.deps import ActiveUser, Db, get_active_user
from app.core.security import decode_access_token, utcnow
from app.db.models import User

router = APIRouter(prefix="/tv", tags=["television"])
sample = Path(__file__).resolve().parents[2] / "var" / "tv-sample"
headers = {"Cache-Control": "private, no-store"}
segment_count = 15


def require_sample():
    if os.getenv("TV_SAMPLE") != "1" or not (sample / "sample.m3u8").is_file():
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
    return {"path": f"/tv/sample.m3u8?ticket={ticket}"}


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


@router.get("/sample.m3u8")
async def playlist(db: Db, ticket: str):
    await authorize(db, ticket)
    # The sample is exactly 15 aligned four-second segments. The wall clock
    # determines the same sliding window for every viewer, including after restart.
    first = int(time.time()) // 4 - 5
    lines = [
        "#EXTM3U",
        "#EXT-X-VERSION:3",
        "#EXT-X-TARGETDURATION:4",
        f"#EXT-X-MEDIA-SEQUENCE:{first}",
        f"#EXT-X-DISCONTINUITY-SEQUENCE:{first // segment_count}",
    ]
    for sequence in range(first, first + 6):
        index = sequence % segment_count
        if index == 0 and sequence != first:
            lines.append("#EXT-X-DISCONTINUITY")
        lines.extend(["#EXTINF:4.000,", f"{index}.ts?ticket={ticket}"])
    return Response(
        "\n".join(lines) + "\n", media_type="application/vnd.apple.mpegurl", headers=headers
    )


@router.get("/{index}.ts")
async def segment(index: int, db: Db, ticket: str):
    await authorize(db, ticket)
    if not 0 <= index < segment_count:
        raise HTTPException(404)
    return FileResponse(sample / f"{index}.ts", media_type="video/mp2t", headers=headers)
