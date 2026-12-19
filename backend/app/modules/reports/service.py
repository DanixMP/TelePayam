import json
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings
from app.core.enums import AccountStatus, ReportStatus, UserRole
from app.core.errors import AppError
from app.core.policy import require_conversation
from app.core.security import encrypt_text, utcnow
from app.db.models import (
    Conversation,
    Message,
    Report,
    ReportAccessGrant,
    User,
)
from app.modules.messages import service as message_service
from app.modules.realtime.events import broadcast_conversation, broadcast_users
from app.modules.reports.schemas import ReportCreate


async def create_report(
    db: AsyncSession,
    reporter: User,
    payload: ReportCreate,
    settings: Settings,
) -> Report:
    evidence: dict = {
        "target_type": payload.target_type,
        "target_id": str(payload.target_id),
        "captured_at": utcnow().isoformat(),
        "messages": [],
    }
    conversation: Conversation | None = None
    center_seq = 0
    if payload.conversation_id:
        conversation, _ = await require_conversation(db, reporter, payload.conversation_id, "read")
    if payload.message_id:
        message = await db.get(Message, payload.message_id)
        if not message or not conversation or message.conversation_id != conversation.id:
            raise AppError(422, "invalid_report_target", "Reported message is unavailable")
        center_seq = message.seq
    if payload.target_type == "message" and not payload.message_id:
        raise AppError(422, "message_required", "A message ID is required")
    if payload.target_type in {"group", "channel"}:
        if not conversation or payload.target_id != conversation.id:
            raise AppError(422, "invalid_report_target", "Reported conversation is unavailable")
        if conversation.type != payload.target_type:
            raise AppError(422, "invalid_report_target", "Report type does not match conversation")
    if payload.target_type == "user" and not await db.get(User, payload.target_id):
        raise AppError(422, "invalid_report_target", "Reported user is unavailable")
    if conversation:
        if not center_seq:
            center_seq = conversation.last_seq
        minimum = max(1, center_seq - settings.report_context_messages)
        maximum = center_seq + settings.report_context_messages
        context = list(
            await db.scalars(
                select(Message)
                .where(
                    Message.conversation_id == conversation.id,
                    Message.seq.between(minimum, maximum),
                )
                .order_by(Message.seq)
            )
        )
        evidence["conversation"] = {
            "id": str(conversation.id),
            "type": conversation.type,
            "title": conversation.title,
        }
        evidence["messages"] = [
            (await message_service.serialize_message(db, item, settings)).model_dump(mode="json")
            for item in context
        ]
    report = Report(
        reporter_id=reporter.id,
        target_type=payload.target_type,
        target_id=payload.target_id,
        conversation_id=payload.conversation_id,
        message_id=payload.message_id,
        reason=payload.reason,
        note=payload.note,
        evidence_enc=encrypt_text(json.dumps(evidence), settings),
    )
    db.add(report)
    await db.commit()
    await db.refresh(report)
    return report


async def apply_resolution(
    db: AsyncSession,
    report: Report,
    outcome: str,
    note: str | None,
    actor_id: UUID,
) -> tuple[Message | None, User | None]:
    """Record an outcome, revoke review grants, and return side-effect targets.

    Callers keep ownership of authorization, auditing, commit, and notification.
    """

    report.status = (
        ReportStatus.DISMISSED.value if outcome == "dismiss" else ReportStatus.RESOLVED.value
    )
    report.resolved_at = utcnow()
    report.resolved_by = actor_id
    report.resolution = f"{outcome}: {note or ''}".strip()
    removed_message: Message | None = None
    banned_user: User | None = None
    if outcome == "remove_content":
        if not report.message_id:
            raise AppError(422, "message_required", "Content removal requires a reported message")
        removed_message = await db.get(Message, report.message_id)
        if not removed_message:
            raise AppError(404, "message_not_found", "Reported message was not found")
        if not removed_message.deleted_at:
            removed_message.deleted_at = utcnow()
            removed_message.body_enc = None
    elif outcome == "ban":
        target_id = report.target_id
        if report.target_type == "message" and report.message_id:
            target_message = await db.get(Message, report.message_id)
            if target_message:
                target_id = target_message.sender_id
        banned_user = await db.get(User, target_id)
        if not banned_user or banned_user.role not in {
            UserRole.STUDENT.value,
            UserRole.PROFESSOR.value,
        }:
            raise AppError(422, "unsafe_ban_target", "This report target cannot be banned")
        banned_user.status = AccountStatus.BANNED.value
    grants = list(
        await db.scalars(
            select(ReportAccessGrant).where(
                ReportAccessGrant.report_id == report.id,
                ReportAccessGrant.revoked_at.is_(None),
            )
        )
    )
    for grant in grants:
        grant.revoked_at = utcnow()
    return removed_message, banned_user


async def announce_resolution(
    db: AsyncSession,
    report: Report,
    outcome: str,
    removed_message: Message | None,
    banned_user: User | None,
) -> None:
    event_data = {
        "report_id": str(report.id),
        "status": report.status,
        "outcome": outcome,
        "conversation_id": str(report.conversation_id) if report.conversation_id else None,
    }
    await broadcast_users([report.reporter_id], "report.resolved", event_data)
    if report.conversation_id:
        await broadcast_conversation(
            db,
            report.conversation_id,
            "report.review_resolved",
            {**event_data, "under_review": False},
        )
    if removed_message:
        await broadcast_conversation(
            db,
            removed_message.conversation_id,
            "msg.deleted",
            {
                "id": str(removed_message.id),
                "conv": str(removed_message.conversation_id),
                "seq": removed_message.seq,
            },
        )
    if banned_user:
        await broadcast_users(
            [banned_user.id],
            "account.status",
            {"status": AccountStatus.BANNED.value, "reason": "moderation"},
        )
