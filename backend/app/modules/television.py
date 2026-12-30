"""Authenticated HLS gateway for the local university channel."""

import os
import re
from datetime import timedelta
from uuid import UUID

import jwt
from fastapi import APIRouter, HTTPException, Response
from fastapi.responses import FileResponse
from pydantic import BaseModel, Field
from sqlalchemy import delete, select

from app.core.config import get_settings
from app.core.deps import ActiveUser, AdminUser, Db, get_active_user
from app.core.security import decode_access_token, utcnow
from app.db.models import TvChannel, TvChannelItem, TvProgram, TvVideo, User
from app.modules.tv_catalog import media, render, snapshot, video_data

router = APIRouter(prefix="/tv", tags=["television"])
headers = {"Cache-Control": "private, no-store"}
playlists = {"master.m3u8", "360p.m3u8", "480p.m3u8", "720p.m3u8"}
segment_path = re.compile(r"/media/([a-f0-9-]{36})/(360p|480p|720p)/(seg_\d{5,}\.ts)")


def require_tv():
    if os.getenv("TV_SAMPLE") != "1":
        raise HTTPException(404)


@router.post("/playback")
async def playback(user: ActiveUser, db: Db, response: Response):
    require_tv()
    if await db.get(TvChannel, "main") is None:
        raise HTTPException(503, "TV channel is not configured")
    settings = get_settings()
    ticket = jwt.encode(
        {
            "iss": settings.jwt_issuer,
            "sub": str(user.id),
            "role": user.role,
            "type": "tv-main",
            "exp": utcnow() + timedelta(minutes=15),
        },
        settings.jwt_secret,
        algorithm="HS256",
    )
    response.headers.update(headers)
    return {"path": f"/tv/master.m3u8?ticket={ticket}"}


async def authorize(db: Db, ticket: str):
    require_tv()
    try:
        claims = decode_access_token(ticket, get_settings())
        if claims.get("type") != "tv-main":
            raise ValueError
        user_id = UUID(claims["sub"])
    except (jwt.InvalidTokenError, ValueError, KeyError) as exc:
        raise HTTPException(401) from exc
    user = await db.get(User, user_id)
    if user is None or claims.get("role") != user.role:
        raise HTTPException(401)
    await get_active_user(user)


@router.get("/home")
async def home(user: ActiveUser, db: Db):
    require_tv()
    return await render(await snapshot(db), "now")


@router.get("/channels/main/schedule")
async def schedule(user: ActiveUser, db: Db):
    require_tv()
    return await render(await snapshot(db), "schedule")


@router.get("/videos")
async def videos(user: ActiveUser, db: Db):
    require_tv()
    rows = await db.scalars(select(TvVideo).order_by(TvVideo.created_at.desc()))
    return [video_data(video) for video in rows]


class ProgramInput(BaseModel):
    video_id: UUID
    start_ms: int = Field(gt=0, le=253402300799999)


class Programming(BaseModel):
    items: list[UUID] = Field(max_length=500)
    programs: list[ProgramInput] = Field(max_length=500)


@router.put("/channels/main/programming")
async def update_programming(payload: Programming, user: AdminUser, db: Db):
    require_tv()
    channel = await db.get(TvChannel, "main", with_for_update=True)
    if channel is None:
        raise HTTPException(503, "TV channel is not configured")
    ids = set(payload.items) | {p.video_id for p in payload.programs}
    available = await db.scalars(select(TvVideo.id).where(TvVideo.id.in_(ids)))
    if set(available) != ids:
        raise HTTPException(422, "Unknown TV video")
    if len({p.start_ms for p in payload.programs}) != len(payload.programs):
        raise HTTPException(422, "Duplicate start time")
    current = await snapshot(db)
    old = [(p["start_ms"], p["video_id"]) for p in current["programs"]]
    new = sorted((p.start_ms, str(p.video_id)) for p in payload.programs)
    if current["items"] == list(map(str, payload.items)) and old == new:
        return {"updated": False}
    anchors = await render(current, "anchors")
    channel.epoch_ms = anchors["epoch_ms"]
    channel.seq_offset = anchors["seq_offset"]
    channel.disc_offset = anchors["disc_offset"]
    await db.execute(delete(TvChannelItem).where(TvChannelItem.channel_slug == "main"))
    await db.execute(delete(TvProgram).where(TvProgram.channel_slug == "main"))
    db.add_all(
        TvChannelItem(channel_slug="main", position=i, video_id=video_id)
        for i, video_id in enumerate(payload.items)
    )
    db.add_all(TvProgram(channel_slug="main", **p.model_dump()) for p in payload.programs)
    await db.commit()
    return {"updated": True}


@router.get("/{name}.m3u8")
async def playlist(name: str, db: Db, ticket: str):
    await authorize(db, ticket)
    filename = f"{name}.m3u8"
    if filename not in playlists:
        raise HTTPException(404)
    lines = []
    for line in (await render(await snapshot(db), filename)).splitlines():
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
    if await db.get(TvVideo, video_id) is None:
        raise HTTPException(404)
    file = media / str(video_id) / quality / filename
    if not file.is_file():
        raise HTTPException(404)
    return FileResponse(file, media_type="video/mp2t", headers=headers)


@router.get("/vod/{video_id}/{name}.m3u8")
async def vod_playlist(video_id: UUID, name: str, db: Db, ticket: str):
    await authorize(db, ticket)
    if await db.get(TvVideo, video_id) is None:
        raise HTTPException(404)
    if name not in {"master", "360p", "480p", "720p"}:
        raise HTTPException(404)
    root = media / str(video_id)
    file = root / "master.m3u8" if name == "master" else root / name / "index.m3u8"
    if not file.is_file():
        raise HTTPException(404)
    import asyncio

    body = await asyncio.to_thread(file.read_text)
    lines = []
    for line in body.splitlines():
        if line and not line.startswith("#"):
            if name == "master":
                quality = line.replace("\\", "/").split("/")[0]
                if quality not in {"360p", "480p", "720p"}:
                    raise HTTPException(502)
                line = f"{quality}.m3u8?ticket={ticket}"
            else:
                if not re.fullmatch(r"seg_\d{5,}\.ts", line):
                    raise HTTPException(502)
                line = f"../../media/{video_id}/{name}/{line}?ticket={ticket}"
        lines.append(line)
    return Response(
        "\n".join(lines) + "\n", media_type="application/vnd.apple.mpegurl", headers=headers
    )
