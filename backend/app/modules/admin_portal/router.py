import json
from typing import Annotated, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Request
from sqlalchemy import func, or_, select, update
from sqlalchemy.orm import aliased

from app.core.config import Settings, get_settings
from app.core.deps import AdminUser, Db
from app.core.enums import SUPER_ADMIN_PHONE, AccountStatus, ReportStatus, UserRole
from app.core.errors import AppError
from app.core.security import decrypt_text, utcnow
from app.db.models import (
    AuditLog,
    Conversation,
    ConversationMember,
    Device,
    Message,
    ProfessorProfile,
    RefreshToken,
    Report,
    StaffProfile,
    StudentProfile,
    User,
)
from app.modules.admin_portal.schemas import (
    AdminAuditEntry,
    AdminDevice,
    AdminEvidenceMessage,
    AdminOverview,
    AdminPerson,
    AdminReportDetail,
    AdminReportEvidence,
    AdminReportItem,
    AdminReportPage,
    AdminStatusUpdate,
    AdminUserDetail,
    AdminUserPage,
    AdminUserSummary,
)
from app.modules.realtime.events import broadcast_users
from app.modules.reports import service as report_service
from app.modules.reports.schemas import ReportResolution

router = APIRouter(prefix="/admin", tags=["admin"])

STATUS_CHANGEABLE = {
    AccountStatus.ACTIVE.value,
    AccountStatus.SUSPENDED.value,
    AccountStatus.BANNED.value,
}


def _audit(
    actor: User,
    action: str,
    target: str,
    request: Request,
    context: dict | None = None,
) -> AuditLog:
    return AuditLog(
        actor_id=actor.id,
        action=action,
        target=target,
        context=context or {},
        ip=request.client.host if request.client else None,
        created_at=utcnow(),
    )


def _display_name(user: User | None) -> str | None:
    if user is None:
        return None
    name = " ".join(part for part in (user.first_name, user.last_name) if part).strip()
    return name or user.handle or user.phone


def _person(user: User) -> AdminPerson:
    return AdminPerson(
        id=user.id,
        name=_display_name(user),
        phone=user.phone,
        role=user.role,
    )


def _summary(
    user: User,
    student: StudentProfile | None = None,
    professor: ProfessorProfile | None = None,
    staff: StaffProfile | None = None,
) -> AdminUserSummary:
    department = None
    degree = None
    title = None
    university_id = None
    national_id_masked = None
    if student:
        department = student.department
        degree = student.degree
        university_id = student.university_id
        if student.national_id_last4:
            national_id_masked = f"******{student.national_id_last4}"
    elif professor:
        department = professor.department
        title = professor.title
    elif staff:
        department = staff.department
    return AdminUserSummary(
        id=user.id,
        phone=user.phone,
        first_name=user.first_name,
        last_name=user.last_name,
        handle=user.handle,
        role=user.role,
        status=user.status,
        created_at=user.created_at,
        last_seen=user.last_seen,
        degree=degree,
        department=department,
        title=title,
        university_id=university_id,
        national_id_masked=national_id_masked,
    )


def _phone_digits(term: str) -> str:
    digits = "".join(character for character in term if character.isdigit())
    if digits.startswith("0098"):
        digits = digits[4:]
    elif digits.startswith("98"):
        digits = digits[2:]
    elif digits.startswith("0"):
        digits = digits[1:]
    return digits


def _search_filter(term: str):
    pattern = f"%{term}%"
    clauses = [
        User.first_name.ilike(pattern),
        User.last_name.ilike(pattern),
        User.handle.ilike(pattern),
    ]
    digits = _phone_digits(term)
    if digits:
        clauses.append(User.phone.contains(digits))
    clauses.append(
        User.id.in_(
            select(StudentProfile.user_id).where(
                StudentProfile.university_id.ilike(pattern)
            )
        )
    )
    return or_(*clauses)


def _user_statement():
    return (
        select(User, StudentProfile, ProfessorProfile, StaffProfile)
        .outerjoin(StudentProfile, StudentProfile.user_id == User.id)
        .outerjoin(ProfessorProfile, ProfessorProfile.user_id == User.id)
        .outerjoin(StaffProfile, StaffProfile.user_id == User.id)
    )


async def _summary_for(db, user: User) -> AdminUserSummary:
    return _summary(
        user,
        await db.get(StudentProfile, user.id),
        await db.get(ProfessorProfile, user.id),
        await db.get(StaffProfile, user.id),
    )


def _can_change_status(actor: User, target: User) -> bool:
    if target.id == actor.id or target.role == UserRole.SUPER_ADMIN.value:
        return False
    if target.role == UserRole.ADMIN.value and actor.role != UserRole.SUPER_ADMIN.value:
        return False
    return target.status in STATUS_CHANGEABLE


@router.get("/overview", response_model=AdminOverview)
async def portal_overview(db: Db, _: AdminUser):
    role_rows = (await db.execute(select(User.role, func.count()).group_by(User.role))).all()
    status_rows = (
        await db.execute(select(User.status, func.count()).group_by(User.status))
    ).all()
    report_rows = (
        await db.execute(select(Report.status, func.count()).group_by(Report.status))
    ).all()
    users_by_role = {role.value: 0 for role in UserRole}
    users_by_role.update({role: count for role, count in role_rows})
    users_by_status = {status.value: 0 for status in AccountStatus}
    users_by_status.update({status: count for status, count in status_rows})
    reports_by_status = {status.value: 0 for status in ReportStatus}
    reports_by_status.update({status: count for status, count in report_rows})
    return AdminOverview(
        users_total=sum(users_by_role.values()),
        users_by_role=users_by_role,
        users_by_status=users_by_status,
        reports_by_status=reports_by_status,
        pending_approvals=users_by_status.get(AccountStatus.PENDING_APPROVAL.value, 0),
        open_reports=reports_by_status.get(ReportStatus.OPEN.value, 0)
        + reports_by_status.get(ReportStatus.ASSIGNED.value, 0),
    )


@router.get("/users", response_model=AdminUserPage)
async def list_accounts(
    db: Db,
    _: AdminUser,
    search: str | None = Query(default=None, max_length=120),
    role: UserRole | None = None,
    status: AccountStatus | None = None,
    limit: int = Query(default=25, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
):
    conditions = []
    term = (search or "").strip()
    if term:
        conditions.append(_search_filter(term))
    if role is not None:
        conditions.append(User.role == role.value)
    if status is not None:
        conditions.append(User.status == status.value)
    base = _user_statement().where(*conditions)
    total = await db.scalar(select(func.count()).select_from(base.subquery()))
    rows = (
        await db.execute(
            base.order_by(User.created_at.desc(), User.id).limit(limit).offset(offset)
        )
    ).all()
    return AdminUserPage(
        items=[
            _summary(user, student, professor, staff)
            for user, student, professor, staff in rows
        ],
        total=total or 0,
        limit=limit,
        offset=offset,
    )


@router.get("/users/{user_id}", response_model=AdminUserDetail)
async def account_detail(user_id: UUID, db: Db, admin: AdminUser):
    user = await db.get(User, user_id)
    if not user:
        raise AppError(404, "user_not_found", "Account was not found")
    student = await db.get(StudentProfile, user_id)
    professor = await db.get(ProfessorProfile, user_id)
    staff = await db.get(StaffProfile, user_id)
    conversations = await db.scalar(
        select(func.count())
        .select_from(ConversationMember)
        .where(ConversationMember.user_id == user_id)
    )
    messages = await db.scalar(
        select(func.count()).select_from(Message).where(Message.sender_id == user_id)
    )
    reports_filed = await db.scalar(
        select(func.count()).select_from(Report).where(Report.reporter_id == user_id)
    )
    reports_against = await db.scalar(
        select(func.count())
        .select_from(Report)
        .where(Report.target_type == "user", Report.target_id == user_id)
    )
    message_reports_against = await db.scalar(
        select(func.count())
        .select_from(Report)
        .join(Message, Message.id == Report.message_id)
        .where(Message.sender_id == user_id)
    )
    devices = list(
        await db.scalars(
            select(Device)
            .where(Device.user_id == user_id, Device.revoked_at.is_(None))
            .order_by(Device.last_seen.desc())
        )
    )
    entries = list(
        await db.scalars(
            select(AuditLog)
            .where(AuditLog.target == str(user_id))
            .order_by(AuditLog.created_at.desc())
            .limit(10)
        )
    )
    actor_ids = {entry.actor_id for entry in entries if entry.actor_id}
    actors = {
        actor.id: _display_name(actor)
        for actor in await db.scalars(select(User).where(User.id.in_(actor_ids)))
    }
    summary = _summary(user, student, professor, staff)
    return AdminUserDetail(
        **summary.model_dump(),
        birthday=user.birthday,
        bio=user.bio,
        hide_presence=user.hide_presence,
        share_birthday=user.share_birthday,
        share_profile_media=user.share_profile_media,
        totp_enabled=user.totp_enabled,
        correction_note=user.correction_note,
        staff_permissions=staff.permissions if staff else None,
        conversations=conversations or 0,
        messages=messages or 0,
        reports_filed=reports_filed or 0,
        reports_against=(reports_against or 0) + (message_reports_against or 0),
        devices=[
            AdminDevice(platform=device.platform, name=device.name, last_seen=device.last_seen)
            for device in devices
        ],
        recent_audit=[
            AdminAuditEntry(
                action=entry.action,
                actor_name=actors.get(entry.actor_id) if entry.actor_id else None,
                created_at=entry.created_at,
            )
            for entry in entries
        ],
        can_change_status=_can_change_status(admin, user),
    )


@router.post("/users/{user_id}/status", response_model=AdminUserSummary)
async def change_account_status(
    user_id: UUID,
    payload: AdminStatusUpdate,
    request: Request,
    db: Db,
    admin: AdminUser,
):
    user = await db.get(User, user_id)
    if not user:
        raise AppError(404, "user_not_found", "Account was not found")
    if user.id == admin.id:
        raise AppError(422, "self_status_change", "You cannot change your own account status")
    if user.role == UserRole.SUPER_ADMIN.value or user.phone == SUPER_ADMIN_PHONE:
        raise AppError(403, "protected_account", "The super admin account cannot be changed")
    if user.role == UserRole.ADMIN.value and admin.role != UserRole.SUPER_ADMIN.value:
        raise AppError(
            403,
            "admin_protected",
            "Only the super admin can change an administrator account",
        )
    if user.status not in STATUS_CHANGEABLE:
        raise AppError(
            409,
            "account_not_moderatable",
            "Pending and rejected accounts are managed through the approval queue",
        )
    if user.status == payload.status:
        raise AppError(409, "status_unchanged", "That account status is already set")
    reason = (payload.reason or "").strip() or None
    if payload.status in {AccountStatus.SUSPENDED.value, AccountStatus.BANNED.value} and not reason:
        raise AppError(422, "reason_required", "A reason is required to suspend or ban an account")
    previous = user.status
    user.status = payload.status
    now = utcnow()
    if payload.status != AccountStatus.ACTIVE.value:
        await db.execute(
            update(RefreshToken)
            .where(RefreshToken.user_id == user.id, RefreshToken.revoked_at.is_(None))
            .values(revoked_at=now)
        )
        await db.execute(
            update(Device)
            .where(Device.user_id == user.id, Device.revoked_at.is_(None))
            .values(revoked_at=now)
        )
    db.add(
        _audit(
            admin,
            "user.status_changed",
            str(user.id),
            request,
            {"from": previous, "to": payload.status, "reason": reason},
        )
    )
    await db.commit()
    await db.refresh(user)
    await broadcast_users(
        [user.id],
        "account.status",
        {"status": payload.status, "reason": reason or "admin"},
    )
    return await _summary_for(db, user)


def _conversation_label(conversation: Conversation | None) -> str | None:
    if conversation is None:
        return None
    return conversation.title or (f"@{conversation.handle}" if conversation.handle else None)


async def _target_metadata(db, reports: list[Report]):
    user_ids = {report.target_id for report in reports if report.target_type == "user"}
    conversation_ids = {
        report.conversation_id for report in reports if report.conversation_id
    } | {report.target_id for report in reports if report.target_type in {"group", "channel"}}
    users = (
        {
            user.id: user
            for user in await db.scalars(select(User).where(User.id.in_(user_ids)))
        }
        if user_ids
        else {}
    )
    conversations = (
        {
            conversation.id: conversation
            for conversation in await db.scalars(
                select(Conversation).where(Conversation.id.in_(conversation_ids))
            )
        }
        if conversation_ids
        else {}
    )
    return users, conversations


def _target(report: Report, users: dict, conversations: dict) -> tuple[str | None, str | None]:
    if report.target_type == "user":
        target = users.get(report.target_id)
        return _display_name(target), target.phone if target else None
    if report.target_type in {"group", "channel"}:
        conversation = conversations.get(report.target_id)
        return _conversation_label(conversation), (
            f"@{conversation.handle}" if conversation and conversation.handle else None
        )
    if report.target_type == "message":
        conversation = (
            conversations.get(report.conversation_id) if report.conversation_id else None
        )
        return None, _conversation_label(conversation)
    return None, None


def _report_item(
    report: Report,
    reporter: User,
    assignee: User | None,
    users: dict,
    conversations: dict,
) -> AdminReportItem:
    label, detail = _target(report, users, conversations)
    return AdminReportItem(
        id=report.id,
        target_type=report.target_type,
        target_id=report.target_id,
        target_label=label,
        target_detail=detail,
        reason=report.reason,
        note=report.note,
        status=report.status,
        reporter=_person(reporter),
        assigned_to=_person(assignee) if assignee else None,
        conversation_id=report.conversation_id,
        message_id=report.message_id,
        created_at=report.created_at,
        resolved_at=report.resolved_at,
        resolution=report.resolution,
    )


def _evidence_payload(report: Report, settings: Settings) -> dict | None:
    try:
        return json.loads(decrypt_text(report.evidence_enc, settings))
    except (ValueError, json.JSONDecodeError):
        return None


def _evidence_summary(
    report: Report, settings: Settings
) -> tuple[int, str | None, str | None]:
    evidence = _evidence_payload(report, settings)
    if not evidence:
        return 0, None, None
    conversation = evidence.get("conversation") or {}
    return (
        len(evidence.get("messages") or []),
        conversation.get("title"),
        evidence.get("captured_at"),
    )


async def _report_detail(db, report: Report, settings: Settings) -> AdminReportDetail:
    Reporter = aliased(User)
    Assignee = aliased(User)
    Resolver = aliased(User)
    row = (
        await db.execute(
            select(Report, Reporter, Assignee, Resolver)
            .join(Reporter, Reporter.id == Report.reporter_id)
            .outerjoin(Assignee, Assignee.id == Report.assigned_to)
            .outerjoin(Resolver, Resolver.id == Report.resolved_by)
            .where(Report.id == report.id)
        )
    ).one()
    _, reporter, assignee, resolver = row
    users, conversations = await _target_metadata(db, [report])
    item = _report_item(report, reporter, assignee, users, conversations)
    count, title, captured_at = _evidence_summary(report, settings)
    return AdminReportDetail(
        **item.model_dump(),
        resolved_by=_person(resolver) if resolver else None,
        evidence_captured_at=captured_at,
        evidence_message_count=count,
        evidence_conversation_title=title,
    )


@router.get("/reports", response_model=AdminReportPage)
async def list_reports(
    db: Db,
    _: AdminUser,
    status: ReportStatus | None = None,
    target_type: Literal["message", "user", "group", "channel"] | None = None,
    search: str | None = Query(default=None, max_length=120),
    limit: int = Query(default=25, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
):
    Reporter = aliased(User)
    Assignee = aliased(User)
    conditions = []
    if status is not None:
        conditions.append(Report.status == status.value)
    if target_type is not None:
        conditions.append(Report.target_type == target_type)
    term = (search or "").strip()
    if term:
        pattern = f"%{term}%"
        clauses = [
            Report.reason.ilike(pattern),
            Report.note.ilike(pattern),
            Reporter.first_name.ilike(pattern),
            Reporter.last_name.ilike(pattern),
        ]
        digits = _phone_digits(term)
        if digits:
            clauses.append(Reporter.phone.contains(digits))
        conditions.append(or_(*clauses))
    rows_query = (
        select(Report, Reporter, Assignee)
        .join(Reporter, Reporter.id == Report.reporter_id)
        .outerjoin(Assignee, Assignee.id == Report.assigned_to)
        .where(*conditions)
    )
    total = await db.scalar(select(func.count()).select_from(rows_query.subquery()))
    rows = (
        await db.execute(
            rows_query.order_by(Report.created_at.desc(), Report.id).limit(limit).offset(offset)
        )
    ).all()
    reports = [row[0] for row in rows]
    users, conversations = await _target_metadata(db, reports)
    return AdminReportPage(
        items=[
            _report_item(report, reporter, assignee, users, conversations)
            for report, reporter, assignee in rows
        ],
        total=total or 0,
        limit=limit,
        offset=offset,
    )


@router.get("/reports/{report_id}", response_model=AdminReportDetail)
async def report_detail(
    report_id: UUID,
    db: Db,
    _: AdminUser,
    settings: Annotated[Settings, Depends(get_settings)],
):
    report = await db.get(Report, report_id)
    if not report:
        raise AppError(404, "report_not_found", "Report was not found")
    return await _report_detail(db, report, settings)


@router.get("/reports/{report_id}/evidence", response_model=AdminReportEvidence)
async def report_evidence(
    report_id: UUID,
    request: Request,
    db: Db,
    admin: AdminUser,
    settings: Annotated[Settings, Depends(get_settings)],
):
    report = await db.get(Report, report_id)
    if not report:
        raise AppError(404, "report_not_found", "Report was not found")
    evidence = _evidence_payload(report, settings)
    if evidence is None:
        raise AppError(500, "evidence_unavailable", "Report evidence could not be read")
    raw_messages = evidence.get("messages") or []
    sender_ids: set[UUID] = set()
    for message in raw_messages:
        try:
            sender_ids.add(UUID(str(message.get("sender_id"))))
        except (TypeError, ValueError):
            continue
    senders = {
        sender.id: _display_name(sender)
        for sender in await db.scalars(select(User).where(User.id.in_(sender_ids)))
    }
    items = []
    for message in raw_messages:
        try:
            message_id = UUID(str(message["id"]))
            sender_id = UUID(str(message["sender_id"]))
        except (KeyError, TypeError, ValueError):
            continue
        items.append(
            AdminEvidenceMessage(
                id=message_id,
                sender_id=sender_id,
                sender_name=senders.get(sender_id) or str(sender_id),
                type=str(message.get("type") or "text"),
                body=message.get("body"),
                seq=int(message.get("seq") or 0),
                created_at=message.get("created_at"),
                deleted_at=message.get("deleted_at"),
            )
        )
    db.add(
        _audit(
            admin,
            "report.evidence_viewed",
            str(report.id),
            request,
            {"messages": len(items)},
        )
    )
    await db.commit()
    conversation = evidence.get("conversation") or {}
    return AdminReportEvidence(
        report_id=report.id,
        captured_at=evidence.get("captured_at"),
        conversation_title=conversation.get("title"),
        messages=items,
    )


@router.post("/reports/{report_id}/resolve", response_model=AdminReportDetail)
async def resolve_report(
    report_id: UUID,
    payload: ReportResolution,
    request: Request,
    db: Db,
    admin: AdminUser,
    settings: Annotated[Settings, Depends(get_settings)],
):
    report = await db.get(Report, report_id)
    if not report:
        raise AppError(404, "report_not_found", "Report was not found")
    if report.status not in {ReportStatus.OPEN.value, ReportStatus.ASSIGNED.value}:
        raise AppError(409, "report_closed", "Report is already closed")
    if report.reporter_id == admin.id or report.target_id == admin.id:
        raise AppError(403, "moderator_conflict", "A reviewer cannot act on their own case")
    if report.target_type == "message" and report.message_id:
        reported_message = await db.get(Message, report.message_id)
        if reported_message and reported_message.sender_id == admin.id:
            raise AppError(403, "moderator_conflict", "A reviewer cannot act on their own case")
    removed_message, banned_user = await report_service.apply_resolution(
        db, report, payload.outcome, payload.note, admin.id
    )
    db.add(
        _audit(
            admin,
            "report.resolve",
            str(report.id),
            request,
            {"outcome": payload.outcome, "source": "admin_panel"},
        )
    )
    await db.commit()
    await db.refresh(report)
    await report_service.announce_resolution(
        db, report, payload.outcome, removed_message, banned_user
    )
    return await _report_detail(db, report, settings)
