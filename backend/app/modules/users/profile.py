from datetime import UTC, datetime, timedelta
from typing import Literal
from uuid import UUID

from sqlalchemy import update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.enums import AccountStatus
from app.core.errors import AppError
from app.db.models import Media, User
from app.modules.realtime.events import broadcast_users, presence_peers
from app.modules.realtime.manager import manager
from app.modules.users.schemas import PeerProfile, PublicBirthday

MAX_PROFILE_PHOTOS = 20


async def lock_profile(db: AsyncSession, user: User) -> None:
    # Acquire a write lock before reading the gallery, including on SQLite.
    await db.execute(
        update(User).where(User.id == user.id).values(updated_at=User.updated_at),
        execution_options={"synchronize_session": False},
    )
    await db.refresh(user)


async def require_profile_image(db: AsyncSession, user: User, media_id: UUID, code: str) -> None:
    media = await db.get(Media, media_id)
    if not media or media.owner_id != user.id or media.kind != "image" or media.status != "ready":
        raise AppError(422, code, "Choose one of your uploaded photos")


def set_profile_photos(user: User, photos: list[UUID]) -> None:
    user.avatar_id = photos[0] if photos else None
    user.additional_photo_ids = [str(photo) for photo in photos[1:]]


async def change_profile_photo(
    db: AsyncSession, user: User, media_id: UUID, action: Literal["add", "primary", "remove"]
) -> User:
    await lock_profile(db, user)
    photos = user.profile_photo_ids
    if action == "add":
        if media_id not in photos:
            if len(photos) >= MAX_PROFILE_PHOTOS:
                raise AppError(409, "profile_photo_limit", "You can keep up to 20 profile photos")
            await require_profile_image(db, user, media_id, "invalid_avatar")
            photos.append(media_id)
    elif action == "primary":
        if media_id not in photos:
            raise AppError(404, "profile_photo_not_found", "This profile photo was not found")
        photos.remove(media_id)
        photos.insert(0, media_id)
    elif media_id in photos:
        photos.remove(media_id)
    set_profile_photos(user, photos)
    await db.commit()
    return user


# When the exact time must not be shown, ``last_seen`` carries one of these fixed
# 1970 instants instead: an approximate range, as Telegram does. It travels (and
# is cached) like any other time, and the app turns it into words.
SEEN_RECENTLY = datetime(1970, 1, 1, 0, 0, 1, tzinfo=UTC)
SEEN_WITHIN_WEEK = datetime(1970, 1, 1, 0, 0, 2, tzinfo=UTC)
SEEN_WITHIN_MONTH = datetime(1970, 1, 1, 0, 0, 3, tzinfo=UTC)
SEEN_LONG_AGO = datetime(1970, 1, 1, 0, 0, 4, tzinfo=UTC)


def approximate_last_seen(seen: datetime | None) -> datetime:
    if seen is None:
        return SEEN_LONG_AGO
    age = datetime.now(UTC) - seen
    for days, marker in ((3, SEEN_RECENTLY), (7, SEEN_WITHIN_WEEK), (30, SEEN_WITHIN_MONTH)):
        if age <= timedelta(days=days):
            return marker
    return SEEN_LONG_AGO


def visible_presence(user: User, viewer_id: UUID | None = None) -> dict:
    if user.status != AccountStatus.ACTIVE.value:
        return {"is_online": False, "last_seen": SEEN_LONG_AGO}
    seen = user.last_seen
    if seen:
        seen = seen.replace(tzinfo=seen.tzinfo or UTC)
    if user.hide_presence and viewer_id != user.id:
        online = manager.is_online(user.id)
        return {
            "is_online": False,
            "last_seen": SEEN_RECENTLY if online else approximate_last_seen(seen),
        }
    return {
        "is_online": manager.is_online(user.id),
        "last_seen": seen or SEEN_LONG_AGO,
    }


def presence_payload(user: User) -> dict:
    presence = visible_presence(user)
    if presence["last_seen"] is not None:
        presence["last_seen"] = presence["last_seen"].isoformat()
    return presence


async def broadcast_presence(db: AsyncSession, user: User) -> None:
    peers = await presence_peers(db, user.id)
    if peers:
        await broadcast_users(
            [peer.id for peer in peers],
            "presence.update",
            {"user": str(user.id), **presence_payload(user)},
        )


def peer_profile(user: User, viewer_id: UUID) -> PeerProfile:
    photos = user.profile_photo_ids
    return PeerProfile(
        id=user.id,
        first_name=user.first_name,
        last_name=user.last_name,
        handle=user.handle,
        role=user.role,
        avatar_id=user.avatar_id,
        bio=user.bio,
        profile_photo_ids=photos if user.share_profile_media else photos[:1],
        banner_media_id=user.banner_media_id if user.share_profile_media else None,
        banner_preset=user.banner_preset if user.share_profile_media else None,
        banner_pixels=user.banner_pixels if user.share_profile_media else None,
        birthday=(
            PublicBirthday(month=user.birthday.month, day=user.birthday.day)
            if user.share_birthday and user.birthday
            else None
        ),
        **visible_presence(user, viewer_id),
    )
