from datetime import date, datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field


class AdminPerson(BaseModel):
    id: UUID
    name: str | None
    phone: str
    role: str


class AdminUserSummary(BaseModel):
    id: UUID
    phone: str
    first_name: str | None
    last_name: str | None
    handle: str | None
    role: str
    status: str
    created_at: datetime
    last_seen: datetime | None
    degree: str | None = None
    department: str | None = None
    title: str | None = None
    university_id: str | None = None
    national_id_masked: str | None = None


class AdminUserPage(BaseModel):
    items: list[AdminUserSummary]
    total: int
    limit: int
    offset: int


class AdminDevice(BaseModel):
    platform: str
    name: str | None
    last_seen: datetime | None


class AdminAuditEntry(BaseModel):
    action: str
    actor_name: str | None
    created_at: datetime


class AdminUserDetail(AdminUserSummary):
    birthday: date | None = None
    bio: str | None = None
    hide_presence: bool
    share_birthday: bool
    share_profile_media: bool
    totp_enabled: bool
    correction_note: str | None
    staff_permissions: dict | None = None
    conversations: int
    messages: int
    reports_filed: int
    reports_against: int
    devices: list[AdminDevice]
    recent_audit: list[AdminAuditEntry]
    can_change_status: bool


class AdminStatusUpdate(BaseModel):
    status: Literal["active", "suspended", "banned"]
    reason: str | None = Field(default=None, max_length=500)


class AdminReportItem(BaseModel):
    id: UUID
    target_type: str
    target_id: UUID
    target_label: str | None
    target_detail: str | None
    reason: str
    note: str | None
    status: str
    reporter: AdminPerson
    assigned_to: AdminPerson | None
    conversation_id: UUID | None
    message_id: UUID | None
    created_at: datetime
    resolved_at: datetime | None
    resolution: str | None


class AdminReportPage(BaseModel):
    items: list[AdminReportItem]
    total: int
    limit: int
    offset: int


class AdminReportDetail(AdminReportItem):
    resolved_by: AdminPerson | None
    evidence_captured_at: datetime | None
    evidence_message_count: int
    evidence_conversation_title: str | None


class AdminEvidenceMessage(BaseModel):
    id: UUID
    sender_id: UUID
    sender_name: str
    type: str
    body: str | None
    seq: int
    created_at: datetime
    deleted_at: datetime | None


class AdminReportEvidence(BaseModel):
    report_id: UUID
    captured_at: datetime | None
    conversation_title: str | None
    messages: list[AdminEvidenceMessage]


class AdminOverview(BaseModel):
    users_total: int
    users_by_role: dict[str, int]
    users_by_status: dict[str, int]
    reports_by_status: dict[str, int]
    pending_approvals: int
    open_reports: int
