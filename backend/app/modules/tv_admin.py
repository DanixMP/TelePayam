import asyncio
import json
import logging
import os
import shutil
import time
from datetime import timedelta
from pathlib import Path
from typing import Annotated
from uuid import UUID, uuid4

import aiofiles
from fastapi import APIRouter, File, Form, HTTPException, UploadFile
from pydantic import BaseModel, Field, StringConstraints
from sqlalchemy import select, update

from app.core.config import get_settings
from app.core.deps import AdminUser, Db
from app.core.security import utcnow
from app.db.models import TvChannel, TvChannelItem, TvProgram, TvUpload, TvVideo
from app.db.session import SessionLocal
from app.modules.television import require_tv
from app.modules.tv_catalog import data_dir, media, snapshot, video_data

router = APIRouter(prefix="/admin/tv", tags=["television"])
logger = logging.getLogger(__name__)
script = Path(__file__).resolve().parents[3] / "tv-engine" / "src" / "prepare.js"
uploads = data_dir / "uploads"
Title = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=255)]
Category = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=120)]


class Metadata(BaseModel):
    title: Title
    category: Category
    description: str = Field(default="", max_length=2000)


@router.get("")
async def dashboard(user: AdminUser, db: Db):
    require_tv()
    state = await snapshot(db) if await db.get(TvChannel, "main") else {"items": [], "programs": []}
    videos = await db.scalars(select(TvVideo).order_by(TvVideo.created_at.desc()))
    jobs = await db.scalars(select(TvUpload).order_by(TvUpload.created_at.desc()))
    return {
        "items": state["items"],
        "programs": state["programs"],
        "videos": [video_data(v) for v in videos],
        "jobs": [
            {"id": j.id, "title": j.title, "status": j.status, "progress": j.progress}
            for j in jobs
        ],
        "max_bytes": get_settings().tv_max_upload_bytes,
    }


@router.post("/uploads", status_code=202)
async def upload(
    user: AdminUser,
    db: Db,
    file: Annotated[UploadFile, File()],
    title: Annotated[Title, Form()],
    category: Annotated[Category, Form()],
    description: Annotated[str, Form(max_length=2000)] = "",
):
    require_tv()
    limit = get_settings().tv_max_upload_bytes
    if file.size is not None and file.size > limit:
        raise HTTPException(413, "File too large")
    # Browsers can send application/octet-stream for a valid local video.
    header = await file.read(12)
    if header[4:8] != b"ftyp" and not header.startswith(b"\x1a\x45\xdf\xa3"):
        raise HTTPException(415, "MP4, MOV, WebM or MKV required")
    await file.seek(0)
    job_id = uuid4()
    uploads.mkdir(parents=True, exist_ok=True)
    path = uploads / f"{job_id}.mp4"
    size = 0
    try:
        async with aiofiles.open(path, "xb") as output:
            while chunk := await file.read(1024 * 1024):
                size += len(chunk)
                if size > limit:
                    raise HTTPException(413, "File too large")
                await output.write(chunk)
        db.add(
            TvUpload(
                id=job_id,
                admin_id=user.id,
                status="queued",
                title=title,
                category=category,
                description=description,
            )
        )
        await db.commit()
    except Exception:
        path.unlink(missing_ok=True)
        raise
    return {"id": job_id, "status": "queued"}


async def convert(job_id: UUID) -> float:
    worker = await asyncio.create_subprocess_exec(
        "node",
        str(script),
        "--upload",
        str(job_id),
        stdout=asyncio.subprocess.PIPE,
        stderr=asyncio.subprocess.DEVNULL,
    )
    try:
        duration = None
        async with asyncio.timeout(3600):
            async for line in worker.stdout:
                message = json.loads(line)
                if "duration" in message:
                    duration = float(message["duration"])
                elif "progress" in message:
                    async with SessionLocal.begin() as db:
                        await db.execute(
                            update(TvUpload)
                            .where(TvUpload.id == job_id, TvUpload.status == "processing")
                            .values(progress=message["progress"])
                        )
            await worker.wait()
    finally:
        if worker.returncode is None:
            worker.kill()
            await worker.wait()
    if worker.returncode or duration is None:
        raise ValueError("Video conversion failed")
    return duration


async def process_next() -> bool:
    async with SessionLocal.begin() as db:
        job_id = await db.scalar(
            select(TvUpload.id)
            .where(TvUpload.status == "queued")
            .order_by(TvUpload.created_at)
            .limit(1)
        )
        if not job_id:
            return False
        claimed = await db.execute(
            update(TvUpload)
            .where(TvUpload.id == job_id, TvUpload.status == "queued")
            .values(status="processing", progress=0)
        )
        if not claimed.rowcount:
            return False
    try:
        duration = await convert(job_id)
        async with SessionLocal.begin() as db:
            job = await db.get(TvUpload, job_id)
            if await db.get(TvChannel, "main") is None:
                db.add(
                    TvChannel(
                        slug="main",
                        title="TelePayam TV",
                        description="شبکهٔ دانشگاه",
                        epoch_ms=int(time.time() * 1000),
                    )
                )
            db.add(
                TvVideo(
                    id=job.id,
                    title=job.title,
                    description=job.description,
                    category=job.category,
                    duration=duration,
                    created_at=int(time.time() * 1000),
                )
            )
            await db.delete(job)
    except (Exception, asyncio.CancelledError) as exc:
        cancelled = isinstance(exc, asyncio.CancelledError)
        async with SessionLocal.begin() as db:
            await db.execute(
                update(TvUpload)
                .where(TvUpload.id == job_id)
                .values(status="queued" if cancelled else "failed")
            )
        if cancelled:
            raise
        logger.exception("TV processing failed for %s", job_id)
    return True


async def upload_worker():
    if os.getenv("TV_SAMPLE") != "1":
        return
    while True:
        try:
            async with SessionLocal.begin() as db:
                await db.execute(
                    update(TvUpload)
                    .where(
                        TvUpload.status == "processing",
                        TvUpload.updated_at < utcnow() - timedelta(hours=2),
                    )
                    .values(status="queued")
                )
            if await process_next():
                continue
        except Exception:
            logger.exception("TV worker failed")
        await asyncio.sleep(3)


@router.patch("/videos/{video_id}")
async def edit_video(video_id: UUID, payload: Metadata, user: AdminUser, db: Db):
    require_tv()
    video = await db.get(TvVideo, video_id)
    if video is None:
        raise HTTPException(404)
    video.title = payload.title
    video.category = payload.category
    video.description = payload.description
    await db.commit()
    return video_data(video)


@router.delete("/videos/{video_id}", status_code=204)
async def remove_video(video_id: UUID, user: AdminUser, db: Db):
    require_tv()
    video = await db.get(TvVideo, video_id)
    if video is None:
        job = await db.get(TvUpload, video_id)
        if not job or job.status != "failed":
            raise HTTPException(404)
        await db.delete(job)
    else:
        for table in (TvChannelItem, TvProgram):
            if await db.scalar(select(table.video_id).where(table.video_id == video_id).limit(1)):
                raise HTTPException(409, "Video is in the lineup or schedule")
        await db.delete(video)
    await db.commit()
    (uploads / f"{video_id}.mp4").unlink(missing_ok=True)
    await asyncio.to_thread(shutil.rmtree, media / str(video_id), ignore_errors=True)
