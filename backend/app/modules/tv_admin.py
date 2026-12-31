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
from sqlalchemy import select, update, func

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

# MVP: Allow disabling the background transcoding worker for constrained VPS
# Default: enabled (1). Set TV_WORKER_ENABLED=0 to disable on 1-core/1GB VPS.
TV_WORKER_ENABLED = os.getenv("TV_WORKER_ENABLED", "1") == "1"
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


@router.post("/import-hls", status_code=201)
async def import_hls(
    user: AdminUser,
    db: Db,
    bundle: Annotated[UploadFile, File(description="tar.gz of pre-built HLS output + meta.json")],
):
    """
    Import a pre-transcoded HLS bundle (for MVP on constrained VPS).
    
    Expected .tar.gz structure:
      {video_id}/
        360p/index.m3u8, seg_*.ts
        480p/index.m3u8, seg_*.ts
        720p/index.m3u8, seg_*.ts
        master.m3u8
        meta.json   # {id, title, description, category, duration_ms, created_at}
        thumb.jpg   # optional
    """
    require_tv()
    import tarfile
    import tempfile
    from pathlib import Path
    
    if not bundle.filename or not bundle.filename.endswith(".tar.gz"):
        raise HTTPException(400, "File must be a .tar.gz archive")
    
    limit = get_settings().tv_max_upload_bytes
    
    with tempfile.TemporaryDirectory() as tmpdir:
        tmpdir = Path(tmpdir)
        archive_path = tmpdir / "bundle.tar.gz"
        
        # Save uploaded archive
        size = 0
        async with aiofiles.open(archive_path, "wb") as f:
            while chunk := await bundle.read(1024 * 1024):
                size += len(chunk)
                if size > limit:
                    raise HTTPException(413, "Archive too large")
                await f.write(chunk)
        
        # Extract and validate
        try:
            with tarfile.open(archive_path, "r:gz") as tar:
                tar.extractall(tmpdir)
        except tarfile.TarError as e:
            raise HTTPException(400, f"Invalid tar.gz: {e}")
        
        # Find video directory (should be exactly one UUID-named dir)
        video_dirs = [d for d in tmpdir.iterdir() if d.is_dir() and len(d.name) == 36]
        if len(video_dirs) != 1:
            raise HTTPException(400, "Archive must contain exactly one video directory (UUID)")
        
        video_dir = video_dirs[0]
        video_id_str = video_dir.name
        
        # Validate UUID format
        try:
            video_id = UUID(video_id_str)
        except ValueError:
            raise HTTPException(400, "Directory name must be a valid UUID")
        
        # Check if video already exists
        if await db.get(TvVideo, video_id):
            raise HTTPException(409, f"Video {video_id} already exists")
        
        # Read and validate meta.json
        meta_path = video_dir / "meta.json"
        if not meta_path.is_file():
            raise HTTPException(400, "meta.json not found in bundle")
        
        try:
            meta = json.loads(meta_path.read_text())
        except json.JSONDecodeError:
            raise HTTPException(400, "Invalid meta.json")
        
        required_fields = {"id", "title", "description", "category", "duration", "created_at"}
        if not all(f in meta for f in required_fields):
            raise HTTPException(400, f"meta.json missing required fields: {required_fields}")
        
        if meta["id"] != video_id_str:
            raise HTTPException(400, "meta.json id does not match directory name")
        
        # Validate HLS structure exists
        for rendition in ("360p", "480p", "720p"):
            pl = video_dir / rendition / "index.m3u8"
            if not pl.is_file():
                raise HTTPException(400, f"Missing {rendition}/index.m3u8")
        
        if not (video_dir / "master.m3u8").is_file():
            raise HTTPException(400, "Missing master.m3u8")
        
        # Move media to permanent location
        target_dir = media / video_id_str
        if target_dir.exists():
            raise HTTPException(409, "Target media directory already exists")
        
        target_dir.parent.mkdir(parents=True, exist_ok=True)
        video_dir.rename(target_dir)
        
        # Create DB records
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
                id=video_id,
                title=meta["title"],
                description=meta["description"],
                category=meta["category"],
                duration=meta["duration"],
                created_at=meta["created_at"],
            )
        )
        
        # Append to filler lineup
        pos = await db.scalar(
            select(func.count(TvChannelItem.id)).where(TvChannelItem.channel_slug == "main")
        )
        db.add(TvChannelItem(channel_slug="main", position=pos or 0, video_id=video_id))
        
        await db.commit()
        
        # Invalidate tv-engine cache
        from app.modules.tv_catalog import invalidate
        invalidate(video_id)
        
        return {"id": str(video_id), "status": "imported", "title": meta["title"]}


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
    if not TV_WORKER_ENABLED:
        logger.info("TV worker disabled via TV_WORKER_ENABLED=0")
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
