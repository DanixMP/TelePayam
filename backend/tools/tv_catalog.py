"""Import the phase-one catalog or prepare new videos from the backend directory."""

import argparse
import asyncio
import json
import sqlite3
import time
from contextlib import closing
from pathlib import Path
from uuid import UUID

from app.db.models import TvChannel, TvChannelItem, TvProgram, TvVideo
from app.db.session import SessionLocal
from app.modules.tv_catalog import data_dir, render, snapshot

prepare_script = Path(__file__).resolve().parents[2] / "tv-engine" / "src" / "prepare.js"


def read_legacy(path: Path):
    with closing(sqlite3.connect(path.resolve().as_uri() + "?mode=ro", uri=True)) as source:
        source.row_factory = sqlite3.Row
        channel = source.execute("SELECT * FROM channels WHERE slug='main'").fetchone()
        if channel is None:
            raise ValueError("Missing main channel")
        videos = source.execute(
            """SELECT id, title, description, category, duration, created_at
               FROM videos WHERE status='ready'"""
        ).fetchall()
        items = source.execute(
            "SELECT video_id FROM channel_items WHERE channel_id=? ORDER BY position",
            (channel["id"],),
        ).fetchall()
        programs = source.execute(
            "SELECT video_id, start_ms FROM channel_programs WHERE channel_id=?",
            (channel["id"],),
        ).fetchall()
    return channel, videos, items, programs


async def import_legacy(path: Path):
    channel, videos, items, programs = read_legacy(path)
    async with SessionLocal.begin() as db:
        if await db.get(TvChannel, "main") is not None:
            raise ValueError("The main channel already exists")
        db.add(
            TvChannel(
                slug="main",
                title=channel["title"],
                description=channel["description"],
                epoch_ms=channel["epoch_ms"],
                seq_offset=channel["seq_offset"],
                disc_offset=channel["disc_offset"],
            )
        )
        for video in videos:
            data = dict(video)
            data["id"] = UUID(data["id"])
            db.add(TvVideo(**data))
        await db.flush()
        db.add_all(
            TvChannelItem(channel_slug="main", position=i, video_id=UUID(row["video_id"]))
            for i, row in enumerate(items)
        )
        db.add_all(
            TvProgram(channel_slug="main", start_ms=row["start_ms"], video_id=UUID(row["video_id"]))
            for row in programs
        )
    print(f"Imported {len(videos)} videos, {len(items)} items, {len(programs)} programmes.")


async def prepare(inputs: list[str]):
    async with SessionLocal() as db:
        if inputs == ["--sample"] and await db.get(TvChannel, "main"):
            raise ValueError("The main channel already exists")
    worker = await asyncio.create_subprocess_exec(
        "node", str(prepare_script), *inputs, stdout=asyncio.subprocess.PIPE
    )
    output, _ = await worker.communicate()
    if worker.returncode:
        raise RuntimeError("Video preparation failed")
    videos = json.loads(output)
    async with SessionLocal.begin() as db:
        channel = await db.get(TvChannel, "main", with_for_update=True)
        if channel is None:
            channel = TvChannel(
                slug="main",
                title="TelePayam TV",
                description="شبکهٔ دانشگاه",
                epoch_ms=int(time.time() * 1000),
            )
            db.add(channel)
            position = 0
        else:
            current = await snapshot(db)
            anchors = await render(current, "anchors")
            channel.epoch_ms = anchors["epoch_ms"]
            channel.seq_offset = anchors["seq_offset"]
            channel.disc_offset = anchors["disc_offset"]
            position = len(current["items"])
        for video in videos:
            video["id"] = UUID(video["id"])
            db.add(TvVideo(**video))
        await db.flush()
        db.add_all(
            TvChannelItem(channel_slug="main", position=i, video_id=video["id"])
            for i, video in enumerate(videos, position)
        )
    print(f"Added {len(videos)} videos.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--legacy", type=Path, nargs="?", const=data_dir / "db" / "webtv.db")
    group.add_argument("--sample", action="store_true")
    group.add_argument("--videos", nargs="+")
    args = parser.parse_args()
    if args.legacy:
        asyncio.run(import_legacy(args.legacy))
    else:
        asyncio.run(prepare(["--sample"] if args.sample else args.videos))
