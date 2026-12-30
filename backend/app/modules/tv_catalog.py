"""The messenger database owns the channel. Node only renders a snapshot."""

import os
from pathlib import Path
from uuid import UUID

import httpx
from fastapi import HTTPException
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.db.models import TvChannel, TvChannelItem, TvProgram, TvVideo

default_data = Path(__file__).resolve().parents[2] / "var" / "tv-engine"
data_dir = Path(os.getenv("TV_DATA_DIR", default_data))
media = data_dir / "media"


def video_data(video: TvVideo) -> dict:
    return {
        "id": str(video.id),
        "title": video.title,
        "description": video.description,
        "category": video.category,
        "duration": video.duration,
        "created_at": video.created_at,
    }


async def snapshot(db: AsyncSession) -> dict:
    channel = await db.get(TvChannel, "main")
    if channel is None:
        raise HTTPException(503, "TV channel is not configured")
    items = await db.scalars(
        select(TvChannelItem.video_id)
        .where(TvChannelItem.channel_slug == channel.slug)
        .order_by(TvChannelItem.position)
    )
    programs = await db.scalars(
        select(TvProgram).where(TvProgram.channel_slug == channel.slug).order_by(TvProgram.start_ms)
    )
    lineup = [str(item) for item in items]
    events = [
        {"id": str(p.id), "video_id": str(p.video_id), "start_ms": p.start_ms} for p in programs
    ]
    ids = {UUID(item) for item in lineup}
    ids.update(UUID(p["video_id"]) for p in events)
    videos = await db.scalars(select(TvVideo).where(TvVideo.id.in_(ids)))
    return {
        "slug": channel.slug,
        "title": channel.title,
        "description": channel.description,
        "epoch_ms": channel.epoch_ms,
        "seq_offset": channel.seq_offset,
        "disc_offset": channel.disc_offset,
        "items": lineup,
        "programs": events,
        "videos": {str(v.id): video_data(v) for v in videos},
    }


async def render(channel: dict, resource: str):
    port = int(os.getenv("TV_PORT", "8090"))
    try:
        async with httpx.AsyncClient(timeout=3, trust_env=False) as client:
            response = await client.post(
                f"http://127.0.0.1:{port}/render",
                json={"channel": channel, "resource": resource},
            )
            response.raise_for_status()
            return response.json()
    except (httpx.HTTPError, ValueError) as exc:
        raise HTTPException(503, "TV channel unavailable") from exc
