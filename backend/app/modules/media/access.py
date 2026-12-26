from sqlalchemy import or_, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.enums import AccountStatus, MemberRole
from app.core.errors import AppError
from app.core.policy import require_conversation
from app.core.security import utcnow
from app.db.models import (
    Conversation,
    ConversationMember,
    Media,
    MediaListen,
    Message,
    MessageAttachment,
    SavedGif,
    ServiceRequest,
    ServiceRequestDocument,
    ServiceRequestMessage,
    Sticker,
    User,
)
from app.modules.stickers.builtin import FEATURED_GIFS


async def is_library_media(db: AsyncSession, user: User, media: Media, kind: str) -> bool:
    if kind == "sticker":
        return bool(
            await db.scalar(select(Sticker.id).where(Sticker.media_id == media.id).limit(1))
        )
    if kind == "animation":
        return media.id in FEATURED_GIFS or bool(await db.get(SavedGif, (user.id, media.id)))
    return False


async def is_listened(db: AsyncSession, user: User, media: Media) -> bool:
    query = select(MediaListen.user_id).where(MediaListen.media_id == media.id)
    if media.owner_id != user.id:
        query = query.where(MediaListen.user_id == user.id)
    return await db.scalar(query.limit(1)) is not None


async def record_listen(db: AsyncSession, user: User, media: Media) -> bool:
    """Remember that the viewer played a voice note; returns their new state."""
    if media.owner_id == user.id:
        # Playing your own note says nothing about the recipient, except in
        # Saved messages, where there is nobody else to wait for.
        chats = select(Message.conversation_id).join(
            MessageAttachment, MessageAttachment.message_id == Message.id
        )
        others = await db.scalar(
            select(ConversationMember.user_id)
            .where(
                ConversationMember.conversation_id.in_(
                    chats.where(MessageAttachment.media_id == media.id)
                ),
                ConversationMember.user_id != user.id,
            )
            .limit(1)
        )
        if others is not None:
            return await is_listened(db, user, media)
    if not await db.get(MediaListen, (media.id, user.id)):
        db.add(MediaListen(media_id=media.id, user_id=user.id, created_at=utcnow()))
        try:
            await db.commit()
        except IntegrityError:
            await db.rollback()  # A second device recorded it first.
    return True


async def can_download(db: AsyncSession, user: User, media: Media) -> bool:
    if media.owner_id == user.id:
        return True
    if await is_library_media(db, user, media, "sticker") or await is_library_media(
        db, user, media, "animation"
    ):
        return True
    if media.kind == "image" and user.status == AccountStatus.ACTIVE.value:
        owner = await db.get(User, media.owner_id)
        if owner and owner.status == AccountStatus.ACTIVE.value:
            if owner.avatar_id == media.id:
                return True
            if owner.share_profile_media and (
                owner.banner_media_id == media.id or str(media.id) in owner.additional_photo_ids
            ):
                return True
    # A group or channel photo is conversation metadata: anyone who may see the
    # conversation's metadata (members, or anyone for public ones) may load it.
    if media.kind == "image":
        avatar_chats = await db.scalars(
            select(Conversation.id).where(Conversation.avatar_id == media.id)
        )
        for chat in avatar_chats:
            try:
                await require_conversation(db, user, chat, "view_metadata")
                return True
            except AppError:
                continue
    # A forward can reference the same file in several chats. Check this viewer's memberships.
    chats = await db.scalars(
        select(Message.conversation_id)
        .distinct()
        .join(MessageAttachment, MessageAttachment.message_id == Message.id)
        .join(ConversationMember, ConversationMember.conversation_id == Message.conversation_id)
        .where(
            MessageAttachment.media_id == media.id,
            Message.deleted_at.is_(None),
            ConversationMember.user_id == user.id,
            ConversationMember.role != MemberRole.BANNED,
        )
    )
    for chat in chats:
        try:
            await require_conversation(db, user, chat, "read")
            return True
        except AppError:
            continue
    allowed = or_(ServiceRequest.student_id == user.id, ServiceRequest.assigned_staff_id == user.id)
    for model, column in [
        (ServiceRequestDocument, ServiceRequestDocument.media_id),
        (ServiceRequestMessage, ServiceRequestMessage.attachment_id),
    ]:
        if await db.scalar(
            select(ServiceRequest.id)
            .join(model, model.request_id == ServiceRequest.id)
            .where(column == media.id, allowed)
            .limit(1)
        ):
            return True
    return False
