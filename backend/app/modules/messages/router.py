from collections import defaultdict
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Response
from sqlalchemy import delete, func, or_, select

from app.core.config import Settings, get_settings
from app.core.deps import ActiveUser, Db
from app.core.enums import ConversationType, MemberRole
from app.core.errors import AppError
from app.core.policy import require_conversation
from app.core.security import encrypt_text, utcnow
from app.db.models import (
    ConversationMember,
    Message,
    MessageAttachment,
    MessagePin,
    MessageReaction,
    MessageReadReceipt,
    Poll,
    PollVote,
    User,
)
from app.modules.messages import service
from app.modules.messages.schemas import (
    MessageCreate,
    MessageEdit,
    MessageOut,
    MessageReactionOut,
    MessageReaderOut,
    MessageReceiptsOut,
    PollVoteUpdate,
    ReactionCreate,
    ReadUpdate,
)
from app.modules.realtime.events import (
    broadcast_conversation,
    broadcast_users,
    conversation_recipients,
)

router = APIRouter(tags=["messages"])

# Groups larger than this do not expose who has seen a message.
RECEIPTS_GROUP_LIMIT = 100
REACTIONS_LIST_LIMIT = 200


@router.get("/conversations/{conversation_id}/messages", response_model=list[MessageOut])
async def list_messages(
    conversation_id: UUID,
    db: Db,
    user: ActiveUser,
    settings: Annotated[Settings, Depends(get_settings)],
    before_seq: int | None = None,
    after_seq: int | None = None,
    limit: int = 50,
):
    await require_conversation(db, user, conversation_id, "read")
    limit = min(max(limit, 1), 100)
    query = select(Message).where(Message.conversation_id == conversation_id)
    if before_seq is not None:
        query = query.where(Message.seq < before_seq)
    if after_seq is not None:
        query = query.where(Message.seq > after_seq)
    query = query.order_by(Message.seq.desc() if before_seq is not None else Message.seq).limit(
        limit
    )
    messages = list(await db.scalars(query))
    if before_seq is not None:
        messages.reverse()
    return [
        await service.serialize_message(db, message, settings, viewer_id=user.id)
        for message in messages
    ]


@router.post(
    "/conversations/{conversation_id}/messages", response_model=MessageOut, status_code=201
)
async def send_message(
    conversation_id: UUID,
    payload: MessageCreate,
    db: Db,
    user: ActiveUser,
    settings: Annotated[Settings, Depends(get_settings)],
):
    message, created = await service.send_message(db, user, conversation_id, payload, settings)
    output = await service.serialize_message(db, message, settings, viewer_id=user.id)
    if created:
        await broadcast_conversation(
            db, conversation_id, "msg.new", output.model_dump(mode="json", exclude={"my_reaction"})
        )
    return output


@router.get("/messages/{message_id}", response_model=MessageOut)
async def get_message(
    message_id: UUID, db: Db, user: ActiveUser, settings: Annotated[Settings, Depends(get_settings)]
):
    message = await db.get(Message, message_id)
    if not message or message.deleted_at:
        raise AppError(404, "message_not_found", "Original message is unavailable")
    await require_conversation(db, user, message.conversation_id, "read")
    return await service.serialize_message(db, message, settings, viewer_id=user.id)


@router.patch("/messages/{message_id}", response_model=MessageOut)
async def edit_message(
    message_id: UUID,
    payload: MessageEdit,
    db: Db,
    user: ActiveUser,
    settings: Annotated[Settings, Depends(get_settings)],
):
    message = await db.get(Message, message_id)
    if not message:
        raise AppError(404, "message_not_found", "Message was not found")
    await require_conversation(db, user, message.conversation_id, "send")
    if message.sender_id != user.id or message.deleted_at:
        raise AppError(403, "forbidden", "Only the sender can edit this message")
    has_text = bool(payload.body.strip())
    if not has_text and not await db.scalar(
        select(MessageAttachment.media_id)
        .where(MessageAttachment.message_id == message.id)
        .limit(1)
    ):
        raise AppError(422, "empty_message", "A message body or attachment is required")
    # An empty edit removes the caption of a media message.
    message.body_enc = encrypt_text(payload.body, settings) if has_text else None
    message.entities = payload.entities
    message.edited_at = utcnow()
    await db.commit()
    output = await service.serialize_message(db, message, settings, viewer_id=user.id)
    await broadcast_conversation(
        db,
        message.conversation_id,
        "msg.edited",
        output.model_dump(mode="json", exclude={"my_reaction"}),
    )
    return output


@router.delete("/messages/{message_id}", status_code=204)
async def delete_message(message_id: UUID, db: Db, user: ActiveUser) -> Response:
    message = await db.get(Message, message_id)
    if not message:
        raise AppError(404, "message_not_found", "Message was not found")
    await require_conversation(db, user, message.conversation_id, "read")
    if message.sender_id != user.id:
        raise AppError(403, "forbidden", "Only the sender can delete this message")
    if not message.deleted_at:
        message.deleted_at = utcnow()
        message.body_enc = None
        await db.commit()
        await broadcast_conversation(
            db,
            message.conversation_id,
            "msg.deleted",
            {"id": str(message.id), "conv": str(message.conversation_id), "seq": message.seq},
        )
    return Response(status_code=204)


@router.put("/messages/{message_id}/reactions", response_model=MessageOut)
async def react(
    message_id: UUID,
    payload: ReactionCreate,
    db: Db,
    user: ActiveUser,
    settings: Annotated[Settings, Depends(get_settings)],
):
    message = await db.get(Message, message_id)
    if not message or message.deleted_at:
        raise AppError(404, "message_not_found", "Message was not found")
    await require_conversation(db, user, message.conversation_id, "read")
    changed = await service.change_reaction(db, message, user.id, payload.emoji)
    return await reaction_response(db, message, user, settings, changed=changed)


@router.delete("/messages/{message_id}/reactions/{emoji}", response_model=MessageOut)
async def remove_reaction(
    message_id: UUID,
    emoji: str,
    db: Db,
    user: ActiveUser,
    settings: Annotated[Settings, Depends(get_settings)],
):
    message = await db.get(Message, message_id)
    if not message or message.deleted_at:
        raise AppError(404, "message_not_found", "Message was not found")
    await require_conversation(db, user, message.conversation_id, "read")
    changed = await service.change_reaction(db, message, user.id, emoji, remove=True)
    return await reaction_response(db, message, user, settings, changed=changed)


async def reaction_response(
    db: Db, message: Message, user: User, settings: Settings, *, changed: bool
) -> MessageOut:
    reactions = await service.reaction_state(db, message.id)
    output = await service.serialize_message(
        db, message, settings, viewer_id=user.id, reactions=reactions
    )
    if changed:
        # Reuse the aggregate snapshot without exposing who sent any reaction.
        recipients_by_reaction: dict[str | None, list[UUID]] = defaultdict(list)
        for recipient in await conversation_recipients(db, message.conversation_id):
            recipients_by_reaction[reactions.by_user.get(recipient)].append(recipient)
        payload = output.model_dump(mode="json")
        for emoji, recipients in recipients_by_reaction.items():
            await broadcast_users(recipients, "msg.reactions", {**payload, "my_reaction": emoji})
    return output


async def require_pin_access(db: Db, user, message: Message):
    conversation, _ = await require_conversation(db, user, message.conversation_id, "read")
    if conversation.type != ConversationType.DM.value:
        await require_conversation(db, user, message.conversation_id, "manage")
    return conversation


@router.put("/messages/{message_id}/pin", status_code=204)
async def pin_message(message_id: UUID, db: Db, user: ActiveUser) -> Response:
    message = await db.get(Message, message_id)
    if not message or message.deleted_at:
        raise AppError(404, "message_not_found", "Message was not found")
    await require_pin_access(db, user, message)
    if not await db.get(MessagePin, (message.conversation_id, message.id)):
        db.add(
            MessagePin(
                conversation_id=message.conversation_id,
                message_id=message.id,
                pinned_by=user.id,
                pinned_at=utcnow(),
            )
        )
        await db.commit()
        await broadcast_conversation(
            db,
            message.conversation_id,
            "msg.pinned",
            {"id": str(message.id), "conv": str(message.conversation_id)},
        )
    return Response(status_code=204)


@router.delete("/messages/{message_id}/pin", status_code=204)
async def unpin_message(message_id: UUID, db: Db, user: ActiveUser) -> Response:
    message = await db.get(Message, message_id)
    if not message:
        raise AppError(404, "message_not_found", "Message was not found")
    await require_pin_access(db, user, message)
    pin = await db.get(MessagePin, (message.conversation_id, message.id))
    if pin:
        await db.delete(pin)
        await db.commit()
        await broadcast_conversation(
            db,
            message.conversation_id,
            "msg.unpinned",
            {"id": str(message.id), "conv": str(message.conversation_id)},
        )
    return Response(status_code=204)


@router.get("/conversations/{conversation_id}/pinned", response_model=list[MessageOut])
async def pinned_messages(
    conversation_id: UUID,
    db: Db,
    user: ActiveUser,
    settings: Annotated[Settings, Depends(get_settings)],
):
    await require_conversation(db, user, conversation_id, "read")
    messages = list(
        await db.scalars(
            select(Message)
            .join(MessagePin, MessagePin.message_id == Message.id)
            .where(MessagePin.conversation_id == conversation_id, Message.deleted_at.is_(None))
            .order_by(MessagePin.pinned_at.desc())
        )
    )
    return [
        await service.serialize_message(db, message, settings, viewer_id=user.id)
        for message in messages
    ]


@router.put("/messages/{message_id}/poll-vote", response_model=MessageOut)
async def vote_poll(
    message_id: UUID,
    payload: PollVoteUpdate,
    db: Db,
    user: ActiveUser,
    settings: Annotated[Settings, Depends(get_settings)],
):
    message = await db.get(Message, message_id)
    poll = await db.get(Poll, message_id)
    if not message or not poll or message.deleted_at:
        raise AppError(404, "poll_not_found", "Poll was not found")
    await require_conversation(db, user, message.conversation_id, "read")
    indexes = set(payload.option_indexes)
    if any(index < 0 or index >= len(poll.options) for index in indexes):
        raise AppError(422, "invalid_poll_option", "A poll option is invalid")
    if not poll.multiple_choice and len(indexes) != 1:
        raise AppError(422, "single_choice_poll", "This poll accepts one option")
    if poll.closed_at:
        raise AppError(409, "poll_closed", "This poll is closed")
    existing = set(
        await db.scalars(
            select(PollVote.option_index).where(
                PollVote.message_id == message.id, PollVote.user_id == user.id
            )
        )
    )
    if existing != indexes:
        await db.execute(
            delete(PollVote).where(PollVote.message_id == message.id, PollVote.user_id == user.id)
        )
        for index in indexes:
            db.add(
                PollVote(
                    message_id=message.id,
                    user_id=user.id,
                    option_index=index,
                    created_at=utcnow(),
                )
            )
        await db.commit()
    output = await service.serialize_message(db, message, settings, viewer_id=user.id)
    if existing != indexes:
        await broadcast_conversation(
            db,
            message.conversation_id,
            "poll.updated",
            output.model_dump(mode="json", exclude={"my_reaction"}),
        )
    return output


@router.put("/conversations/{conversation_id}/read", status_code=204)
async def mark_read(
    conversation_id: UUID, payload: ReadUpdate, db: Db, user: ActiveUser
) -> Response:
    conversation, member = await require_conversation(db, user, conversation_id, "read")
    if payload.seq > conversation.last_seq:
        raise AppError(422, "invalid_seq", "Read sequence exceeds the conversation sequence")
    if member and payload.seq > member.last_read_seq:
        member.last_read_seq = payload.seq
        db.add(
            MessageReadReceipt(
                conversation_id=conversation_id,
                user_id=user.id,
                up_to_seq=payload.seq,
                read_at=utcnow(),
            )
        )
        await db.commit()
        await broadcast_conversation(
            db,
            conversation_id,
            "read.update",
            {"conv": str(conversation_id), "user": str(user.id), "seq": payload.seq},
        )
    return Response(status_code=204)


@router.get("/messages/{message_id}/receipts", response_model=MessageReceiptsOut)
async def message_receipts(message_id: UUID, db: Db, user: ActiveUser) -> MessageReceiptsOut:
    message = await db.get(Message, message_id)
    if not message or message.deleted_at:
        raise AppError(404, "message_not_found", "Message was not found")
    conversation, _ = await require_conversation(db, user, message.conversation_id, "read")
    my_reaction = await db.scalar(
        select(MessageReaction.emoji).where(
            MessageReaction.message_id == message.id, MessageReaction.user_id == user.id
        )
    )
    is_channel = conversation.type == ConversationType.CHANNEL.value
    readers_available = not (
        is_channel
        or (
            conversation.type == ConversationType.GROUP.value
            and conversation.member_count > RECEIPTS_GROUP_LIMIT
        )
    )

    reaction_rows = (
        []
        if is_channel
        else (
            await db.execute(
                select(MessageReaction, User)
                .join(User, User.id == MessageReaction.user_id)
                .where(MessageReaction.message_id == message.id)
                .order_by(MessageReaction.created_at.desc())
                .limit(REACTIONS_LIST_LIMIT)
            )
        ).all()
    )
    reaction_list = [
        MessageReactionOut(user=reactor, emoji=item.emoji, reacted_at=item.created_at)
        for item, reactor in reaction_rows
    ]

    # "Who has seen it" is private to the author of the message.
    if not readers_available or message.sender_id != user.id:
        return MessageReceiptsOut(
            my_reaction=my_reaction,
            available=readers_available,
            reactions_available=not is_channel,
            reactions=reaction_list,
        )

    reactions = {item.user_id: item for item, _ in reaction_rows}
    rows = (
        await db.execute(
            select(ConversationMember, User)
            .join(User, User.id == ConversationMember.user_id)
            .where(
                ConversationMember.conversation_id == message.conversation_id,
                ConversationMember.role != MemberRole.BANNED.value,
                ConversationMember.user_id != message.sender_id,
                or_(
                    ConversationMember.last_read_seq >= message.seq,
                    ConversationMember.user_id.in_(list(reactions)),
                ),
            )
        )
    ).all()
    read_times = dict(
        (
            await db.execute(
                select(MessageReadReceipt.user_id, func.min(MessageReadReceipt.read_at))
                .where(
                    MessageReadReceipt.conversation_id == message.conversation_id,
                    MessageReadReceipt.up_to_seq >= message.seq,
                )
                .group_by(MessageReadReceipt.user_id)
            )
        ).all()
    )
    readers = []
    for _member, member_user in rows:
        reaction = reactions.get(member_user.id)
        # Whoever reacted has certainly seen the message; if no read pointer was
        # recorded, the reaction time is the latest moment they could have seen it.
        read_at = read_times.get(member_user.id) or (reaction.created_at if reaction else None)
        readers.append(
            MessageReaderOut(
                user=member_user,
                read_at=read_at,
                emoji=reaction.emoji if reaction else None,
            )
        )
    readers.sort(
        key=lambda item: item.read_at.timestamp() if item.read_at else 0,
        reverse=True,
    )
    return MessageReceiptsOut(
        my_reaction=my_reaction,
        readers=readers,
        reactions_available=not is_channel,
        reactions=reaction_list,
    )
