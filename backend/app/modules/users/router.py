from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends

from app.core.config import Settings, get_settings
from app.core.deps import ActiveUser, CurrentUser, Db
from app.core.enums import UserRole
from app.core.errors import AppError
from app.db.models import StudentProfile
from app.modules.common import UserSelf
from app.modules.users import profile, service
from app.modules.users.schemas import (
    ProfessorCompletion,
    ProfileSelf,
    ProfileUpdate,
    StudentRegistration,
    StudentSelf,
)

router = APIRouter(prefix="/users", tags=["users"])


@router.get("/me", response_model=ProfileSelf)
async def me(user: CurrentUser):
    return user


@router.patch("/me", response_model=ProfileSelf)
async def update_me(payload: ProfileUpdate, db: Db, user: CurrentUser):
    await profile.lock_profile(db, user)
    changes = payload.model_dump(exclude_unset=True)
    was_hidden = user.hide_presence
    if "avatar_id" in changes:
        avatar = changes.pop("avatar_id")
        others = user.profile_photo_ids[1:]
        if avatar is not None:
            await profile.require_profile_image(db, user, avatar, "invalid_avatar")
        profile.set_profile_photos(user, ([avatar] if avatar else []) + [
            photo for photo in others if photo != avatar
        ])
    if any(key in changes for key in ("banner_media_id", "banner_preset", "banner_pixels")):
        if payload.banner_media_id is not None:
            await profile.require_profile_image(db, user, payload.banner_media_id, "invalid_banner")
        user.banner_media_id = changes.pop("banner_media_id", None)
        user.banner_preset = changes.pop("banner_preset", None)
        user.banner_pixels = changes.pop("banner_pixels", None)
    for field, value in changes.items():
        setattr(user, field, value)
    await db.commit()
    if was_hidden != user.hide_presence:
        await profile.broadcast_presence(db, user)
    return user


@router.put("/me/photos/{media_id}", response_model=ProfileSelf)
async def add_photo(media_id: UUID, db: Db, user: ActiveUser):
    return await profile.change_profile_photo(db, user, media_id, "add")


@router.put("/me/photos/{media_id}/primary", response_model=ProfileSelf)
async def make_photo_primary(media_id: UUID, db: Db, user: ActiveUser):
    return await profile.change_profile_photo(db, user, media_id, "primary")


@router.delete("/me/photos/{media_id}", response_model=ProfileSelf)
async def remove_photo(media_id: UUID, db: Db, user: ActiveUser):
    return await profile.change_profile_photo(db, user, media_id, "remove")


@router.post("/me/student-profile", response_model=UserSelf)
async def student_registration(
    payload: StudentRegistration,
    db: Db,
    user: CurrentUser,
    settings: Annotated[Settings, Depends(get_settings)],
):
    return await service.register_student(db, user, payload, settings)


@router.get("/me/student-profile", response_model=StudentSelf)
async def student_profile(db: Db, user: CurrentUser):
    if user.role != UserRole.STUDENT.value:
        raise AppError(404, "profile_not_found", "Student profile was not found")
    profile = await db.get(StudentProfile, user.id)
    if not profile:
        raise AppError(404, "profile_not_found", "Student profile was not found")
    return StudentSelf(
        **UserSelf.model_validate(user).model_dump(),
        degree=profile.degree,
        department=profile.department,
        university_id=profile.university_id,
        national_id_masked=f"******{profile.national_id_last4}",
    )


@router.post("/me/professor-profile", response_model=UserSelf)
async def professor_completion(payload: ProfessorCompletion, db: Db, user: CurrentUser):
    completed, _ = await service.complete_professor(db, user, payload)
    return completed
