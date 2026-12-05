"""Shared media of a conversation: counts per kind and paged galleries.

Powers the "photos / videos / files / music / links / GIFs" section of a
profile. Everything here is scoped by ``require_conversation`` so only current
members can browse what a chat contains.
"""

import re
from collections.abc import AsyncIterator
from datetime import datetime
from typing import Annotated, Literal
from uuid import UUID

from fastapi import APIRouter, Depends
from pydantic import BaseModel
from sqlalchemy import and_, func, or_, select

from app.core.config import Settings, get_settings
from app.core.deps import ActiveUser, Db
from app.core.errors import AppError
from app.core.policy import require_conversation
from app.core.security import decrypt_text
from app.db.models import Media, Message, MessageAttachment
from app.modules.media.schemas import MediaOut

router = APIRouter(prefix="/{conversation_id}/shared-media", tags=["conversations"])

SharedKind = Literal["photos", "videos", "files", "audio", "links", "gifs"]

# Gallery tab -> Media.kind values that belong to it.
MEDIA_KINDS: dict[str, tuple[str, ...]] = {
    "photos": ("image",),
    "videos": ("video",),
    "gifs": ("gif",),
    "audio": ("audio",),
    "files": ("document", "file"),
}

URL_PATTERN = re.compile(r"(?:https?://|www\.)[^\s<>\"'«»]+", re.IGNORECASE)
URL_TRAILING = ".,;:!?)]}،؛؟»…"
# Message bodies are encrypted at rest, so links can only be found by decrypting.
# These bounds keep one request cheap even in a very long chat.
LINK_SCAN_CHUNK = 500
LINK_SCAN_MAX = 10_000
MAX_PAGE = 100


class SharedMediaSummary(BaseModel):
    photos: int = 0
    videos: int = 0
    files: int = 0
    audio: int = 0
    links: int = 0
    gifs: int = 0


class SharedMediaItem(BaseModel):
    message_id: UUID
    seq: int
    sender_id: UUID
    created_at: datetime
    media: MediaOut | None = None
    url: str | None = None
    text: str | None = None


class SharedMediaPage(BaseModel):
    items: list[SharedMediaItem]
    next_cursor: str | None = None


def extract_links(text: str) -> list[str]:
    links: list[str] = []
    for match in URL_PATTERN.finditer(text):
        url = match.group(0).rstrip(URL_TRAILING)
        if len(url) > 8 and url not in links:
            links.append(url)
    return links


def _attachments():
    return (
        select(Message, Media, MessageAttachment.position)
        .join(MessageAttachment, MessageAttachment.message_id == Message.id)
        .join(Media, Media.id == MessageAttachment.media_id)
    )


def _visible(conversation_id: UUID):
    return (
        Message.conversation_id == conversation_id,
        Message.deleted_at.is_(None),
        # A sticker is chat decoration, not something the other person shared.
        Message.type != "sticker",
    )


async def _link_messages(
    db, settings: Settings, conversation_id: UUID, before_seq: int | None
) -> AsyncIterator[tuple[Message, list[str]]]:
    """Newest-first messages that contain links, with the links they contain."""
    cursor = before_seq
    scanned = 0
    while scanned < LINK_SCAN_MAX:
        query = (
            select(Message)
            .where(*_visible(conversation_id), Message.body_enc.is_not(None))
            .order_by(Message.seq.desc())
            .limit(LINK_SCAN_CHUNK)
        )
        if cursor is not None:
            query = query.where(Message.seq < cursor)
        rows = list(await db.scalars(query))
        if not rows:
            return
        for message in rows:
            try:
                body = decrypt_text(message.body_enc, settings)
            except ValueError:
                continue
            if urls := extract_links(body):
                yield message, urls
        scanned += len(rows)
        cursor = rows[-1].seq


@router.get("/summary", response_model=SharedMediaSummary)
async def shared_media_summary(
    conversation_id: UUID,
    db: Db,
    user: ActiveUser,
    settings: Annotated[Settings, Depends(get_settings)],
):
    await require_conversation(db, user, conversation_id, "read")
    every_kind = [kind for kinds in MEDIA_KINDS.values() for kind in kinds]
    rows = await db.execute(
        select(Media.kind, func.count())
        .select_from(Message)
        .join(MessageAttachment, MessageAttachment.message_id == Message.id)
        .join(Media, Media.id == MessageAttachment.media_id)
        .where(*_visible(conversation_id), Media.status == "ready", Media.kind.in_(every_kind))
        .group_by(Media.kind)
    )
    by_kind = {kind: total for kind, total in rows.all()}
    summary = SharedMediaSummary(
        **{tab: sum(by_kind.get(kind, 0) for kind in kinds) for tab, kinds in MEDIA_KINDS.items()}
    )
    async for _, urls in _link_messages(db, settings, conversation_id, None):
        summary.links += len(urls)
    return summary


def _parse_cursor(raw: str | None) -> tuple[int, int] | None:
    if not raw:
        return None
    seq, _, position = raw.partition(":")
    try:
        return int(seq), int(position or 0)
    except ValueError as exc:
        raise AppError(422, "invalid_cursor", "Cursor is not valid") from exc


@router.get("", response_model=SharedMediaPage)
async def list_shared_media(
    conversation_id: UUID,
    kind: SharedKind,
    db: Db,
    user: ActiveUser,
    settings: Annotated[Settings, Depends(get_settings)],
    before: str | None = None,
    limit: int = 60,
):
    await require_conversation(db, user, conversation_id, "read")
    limit = min(max(limit, 1), MAX_PAGE)
    cursor = _parse_cursor(before)

    if kind == "links":
        items: list[SharedMediaItem] = []
        next_cursor: str | None = None
        async for message, urls in _link_messages(
            db, settings, conversation_id, cursor[0] if cursor else None
        ):
            snippet = decrypt_text(message.body_enc, settings).strip()[:200]
            items.extend(
                SharedMediaItem(
                    message_id=message.id,
                    seq=message.seq,
                    sender_id=message.sender_id,
                    created_at=message.created_at,
                    url=url,
                    text=snippet,
                )
                for url in urls
            )
            if len(items) >= limit:
                # Resume strictly before this message; a message is never split.
                next_cursor = str(message.seq)
                break
        return SharedMediaPage(items=items, next_cursor=next_cursor)

    query = (
        _attachments()
        .where(
            *_visible(conversation_id), Media.status == "ready", Media.kind.in_(MEDIA_KINDS[kind])
        )
        .order_by(Message.seq.desc(), MessageAttachment.position)
    )
    if cursor:
        seq, position = cursor
        query = query.where(
            or_(
                Message.seq < seq,
                and_(Message.seq == seq, MessageAttachment.position > position),
            )
        )
    rows = (await db.execute(query.limit(limit + 1))).all()
    page = rows[:limit]
    next_cursor = f"{page[-1][0].seq}:{page[-1][2]}" if len(rows) > limit else None
    return SharedMediaPage(
        items=[
            SharedMediaItem(
                message_id=message.id,
                seq=message.seq,
                sender_id=message.sender_id,
                created_at=message.created_at,
                media=MediaOut.model_validate(media),
            )
            for message, media, _ in page
        ],
        next_cursor=next_cursor,
    )
