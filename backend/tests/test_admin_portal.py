from uuid import UUID

from sqlalchemy import select

from app.core.config import get_settings
from app.core.enums import SUPER_ADMIN_PHONE, UserRole
from app.core.security import (
    create_access_token,
    encrypt_text,
    keyed_hash,
    utcnow,
)
from app.db.models import (
    AuditLog,
    Device,
    Message,
    RefreshToken,
    Report,
    StudentProfile,
    User,
)

API = "/api/v1"


def auth(user: User) -> dict[str, str]:
    token = create_access_token(user.id, user.role, get_settings())
    return {"Authorization": f"Bearer {token}"}


async def make_user(
    db, phone: str, role: str = UserRole.STUDENT.value, status: str = "active"
) -> User:
    user = User(
        phone=phone,
        role=role,
        status=status,
        first_name=role.title(),
        last_name="User",
        handle=f"{role}_{phone[-4:]}",
    )
    db.add(user)
    await db.commit()
    await db.refresh(user)
    return user


async def make_student(db, phone: str, university_id: str, national_id: str) -> User:
    user = await make_user(db, phone)
    settings = get_settings()
    db.add(
        StudentProfile(
            user_id=user.id,
            national_id_enc=encrypt_text(national_id, settings),
            national_id_hash=keyed_hash(national_id, settings),
            national_id_last4=national_id[-4:],
            degree="MSc",
            department="Engineering",
            university_id=university_id,
        )
    )
    await db.commit()
    return user


async def test_admin_users_list_search_detail_and_status(client, db):
    root = User(
        phone=SUPER_ADMIN_PHONE,
        role=UserRole.SUPER_ADMIN.value,
        status="active",
        first_name="Root",
        last_name="Admin",
    )
    admin = await make_user(db, "+989000000001", UserRole.ADMIN.value)
    student = await make_student(db, "+989120000002", "40310001", "0084575948")
    professor = await make_user(db, "+989120000003", UserRole.PROFESSOR.value)
    pending = await make_user(
        db, "+989120000004", UserRole.STUDENT.value, "pending_approval"
    )
    db.add(root)
    await db.commit()

    assert (await client.get(f"{API}/admin/users")).status_code == 401
    forbidden = await client.get(f"{API}/admin/users", headers=auth(student))
    assert forbidden.status_code == 403

    page = await client.get(f"{API}/admin/users", headers=auth(admin))
    assert page.status_code == 200, page.text
    payload = page.json()
    assert payload["total"] == 5
    assert {row["phone"] for row in payload["items"]} >= {
        "+989120000002",
        "+989120000003",
    }
    assert "0084575948" not in page.text
    assert "national_id_masked" in page.text
    listed = {row["id"]: row for row in payload["items"]}
    assert listed[str(student.id)]["national_id_masked"] == "******5948"
    assert listed[str(student.id)]["university_id"] == "40310001"

    by_name = await client.get(
        f"{API}/admin/users", headers=auth(admin), params={"search": "student"}
    )
    assert by_name.json()["total"] == 2
    by_university = await client.get(
        f"{API}/admin/users", headers=auth(admin), params={"search": "40310001"}
    )
    assert [row["id"] for row in by_university.json()["items"]] == [str(student.id)]
    by_phone = await client.get(
        f"{API}/admin/users", headers=auth(admin), params={"search": "09120000003"}
    )
    assert [row["id"] for row in by_phone.json()["items"]] == [str(professor.id)]
    by_role = await client.get(
        f"{API}/admin/users", headers=auth(admin), params={"role": "professor"}
    )
    assert [row["id"] for row in by_role.json()["items"]] == [str(professor.id)]
    by_status = await client.get(
        f"{API}/admin/users", headers=auth(admin), params={"status": "pending_approval"}
    )
    assert [row["id"] for row in by_status.json()["items"]] == [str(pending.id)]

    detail = await client.get(f"{API}/admin/users/{student.id}", headers=auth(admin))
    assert detail.status_code == 200, detail.text
    body = detail.json()
    assert body["national_id_masked"] == "******5948"
    assert body["degree"] == "MSc" and body["department"] == "Engineering"
    assert body["can_change_status"] is True
    assert "0084575948" not in detail.text

    revealed = await client.get(
        f"{API}/admin/users/{student.id}/national-id", headers=auth(admin)
    )
    assert revealed.json()["national_id"] == "0084575948"
    audit = await db.scalar(
        select(AuditLog).where(AuditLog.action == "student.national_id_viewed")
    )
    assert audit.actor_id == admin.id

    overview = await client.get(f"{API}/admin/overview", headers=auth(admin))
    assert overview.status_code == 200, overview.text
    summary = overview.json()
    assert summary["users_total"] == 5
    assert summary["users_by_role"]["student"] == 2
    assert summary["pending_approvals"] == 1

    # Status changes are audited and revoke live sessions and devices.
    db.add(
        RefreshToken(
            user_id=student.id,
            family_id=student.id,
            token_hash="hashed",
            expires_at=utcnow(),
            created_at=utcnow(),
        )
    )
    db.add(Device(user_id=student.id, platform="android", name="Phone", last_seen=utcnow()))
    await db.commit()
    suspended = await client.post(
        f"{API}/admin/users/{student.id}/status",
        headers=auth(admin),
        json={"status": "suspended", "reason": "Policy review"},
    )
    assert suspended.status_code == 200, suspended.text
    assert suspended.json()["status"] == "suspended"
    assert (
        await db.scalar(select(User.status).where(User.id == student.id))
    ) == "suspended"
    assert (
        await db.scalar(
            select(RefreshToken.revoked_at).where(RefreshToken.user_id == student.id)
        )
    ) is not None
    assert (
        await db.scalar(select(Device.revoked_at).where(Device.user_id == student.id))
    ) is not None
    status_audit = await db.scalar(
        select(AuditLog).where(AuditLog.action == "user.status_changed")
    )
    assert status_audit.context["reason"] == "Policy review"
    assert status_audit.context["from"] == "active"

    assert (
        await client.post(
            f"{API}/admin/users/{student.id}/status",
            headers=auth(admin),
            json={"status": "banned"},
        )
    ).json()["error"]["code"] == "reason_required"
    assert (
        await client.post(
            f"{API}/admin/users/{pending.id}/status",
            headers=auth(admin),
            json={"status": "active"},
        )
    ).json()["error"]["code"] == "account_not_moderatable"
    assert (
        await client.post(
            f"{API}/admin/users/{root.id}/status",
            headers=auth(admin),
            json={"status": "banned", "reason": "no"},
        )
    ).json()["error"]["code"] == "protected_account"
    assert (
        await client.post(
            f"{API}/admin/users/{admin.id}/status",
            headers=auth(admin),
            json={"status": "suspended", "reason": "self"},
        )
    ).json()["error"]["code"] == "self_status_change"
    # Ordinary admins cannot manage another admin; the super admin can.
    target_admin = await make_user(db, "+989000000005", UserRole.ADMIN.value)
    denied = await client.post(
        f"{API}/admin/users/{target_admin.id}/status",
        headers=auth(admin),
        json={"status": "suspended", "reason": "scope"},
    )
    assert denied.json()["error"]["code"] == "admin_protected"
    allowed = await client.post(
        f"{API}/admin/users/{target_admin.id}/status",
        headers=auth(root),
        json={"status": "suspended", "reason": "scope"},
    )
    assert allowed.status_code == 200, allowed.text


async def test_admin_reviews_reports_and_evidence(client, db):
    admin = await make_user(db, "+989000000010", UserRole.ADMIN.value)
    sender = await make_student(db, "+989120000011", "40310011", "0084575955")
    reporter = await make_student(db, "+989120000012", "40310012", "0084575956")

    dm = await client.post(
        f"{API}/conversations/dm", headers=auth(sender), json={"user_id": str(reporter.id)}
    )
    conversation_id = dm.json()["id"]
    sent = await client.post(
        f"{API}/conversations/{conversation_id}/messages",
        headers=auth(sender),
        json={"client_msg_id": "reported", "body": "abusive text"},
    )
    message_id = sent.json()["id"]
    report = await client.post(
        f"{API}/reports",
        headers=auth(reporter),
        json={
            "target_type": "message",
            "target_id": message_id,
            "conversation_id": conversation_id,
            "message_id": message_id,
            "reason": "Harassment or abuse",
            "note": "Repeated messages",
        },
    )
    assert report.status_code == 201, report.text
    report_id = report.json()["id"]

    assert (await client.get(f"{API}/admin/reports")).status_code == 401
    assert (
        await client.get(f"{API}/admin/reports", headers=auth(sender))
    ).status_code == 403

    queue = await client.get(f"{API}/admin/reports", headers=auth(admin))
    assert queue.status_code == 200, queue.text
    assert queue.json()["total"] == 1
    item = queue.json()["items"][0]
    assert item["reason"] == "Harassment or abuse"
    assert item["reporter"]["phone"] == reporter.phone
    assert item["target_type"] == "message"

    by_status = await client.get(
        f"{API}/admin/reports", headers=auth(admin), params={"status": "resolved"}
    )
    assert by_status.json()["total"] == 0

    detail = await client.get(f"{API}/admin/reports/{report_id}", headers=auth(admin))
    assert detail.status_code == 200, detail.text
    assert detail.json()["evidence_message_count"] >= 1
    assert "abusive text" not in detail.text

    evidence = await client.get(
        f"{API}/admin/reports/{report_id}/evidence", headers=auth(admin)
    )
    assert evidence.status_code == 200, evidence.text
    snapshot = evidence.json()
    bodies = [message["body"] for message in snapshot["messages"]]
    assert "abusive text" in bodies
    assert snapshot["messages"][0]["sender_name"] == "Student User"
    audit = await db.scalar(
        select(AuditLog).where(AuditLog.action == "report.evidence_viewed")
    )
    assert audit.actor_id == admin.id and audit.context["messages"] == len(bodies)

    resolved = await client.post(
        f"{API}/admin/reports/{report_id}/resolve",
        headers=auth(admin),
        json={"outcome": "remove_content", "note": "confirmed"},
    )
    assert resolved.status_code == 200, resolved.text
    assert resolved.json()["status"] == "resolved"
    assert resolved.json()["resolution"].startswith("remove_content")
    assert (
        await db.scalar(select(Message.deleted_at).where(Message.id == UUID(message_id)))
    ) is not None
    assert (
        await db.scalar(select(Report.resolved_by).where(Report.id == UUID(report_id)))
    ) == admin.id

    # The evidence snapshot survives content removal.
    evidence = await client.get(
        f"{API}/admin/reports/{report_id}/evidence", headers=auth(admin)
    )
    assert "abusive text" in [message["body"] for message in evidence.json()["messages"]]

    closed = await client.post(
        f"{API}/admin/reports/{report_id}/resolve",
        headers=auth(admin),
        json={"outcome": "dismiss"},
    )
    assert closed.json()["error"]["code"] == "report_closed"

    # Reviewers cannot resolve a case they filed themselves.
    own_report = await client.post(
        f"{API}/reports",
        headers=auth(admin),
        json={
            "target_type": "user",
            "target_id": str(reporter.id),
            "reason": "Other",
        },
    )
    assert own_report.status_code == 201, own_report.text
    conflict = await client.post(
        f"{API}/admin/reports/{own_report.json()['id']}/resolve",
        headers=auth(admin),
        json={"outcome": "dismiss"},
    )
    assert conflict.status_code == 403
    assert conflict.json()["error"]["code"] == "moderator_conflict"

    overview = await client.get(f"{API}/admin/overview", headers=auth(admin))
    assert overview.json()["reports_by_status"]["resolved"] == 1
