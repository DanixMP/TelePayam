from datetime import date
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field, field_validator, model_validator

from app.core.security import utcnow
from app.modules.common import PresenceUserPublic, UserSelf

BannerPreset = Literal[
    "blue_hour", "night_study", "terracotta", "garden", "paper", "sunset", "ocean", "lavender"
]
BANNER_PIXEL_COLUMNS = 32
BANNER_PIXEL_ROWS = 8
BANNER_PIXEL_LENGTH = BANNER_PIXEL_COLUMNS * BANNER_PIXEL_ROWS
_HEX_DIGITS = frozenset("0123456789abcdef")


def is_valid_banner_pixels(value: str) -> bool:
    return len(value) == BANNER_PIXEL_LENGTH and _HEX_DIGITS.issuperset(value)


class StudentRegistration(BaseModel):
    first_name: str = Field(min_length=1, max_length=80)
    last_name: str = Field(min_length=1, max_length=80)
    national_id: str
    degree: Literal["BSc", "MSc", "PhD", "other"]
    department: str = Field(min_length=1, max_length=120)
    university_id: str = Field(min_length=1, max_length=50)


class ProfessorCompletion(BaseModel):
    first_name: str = Field(min_length=1, max_length=80)
    last_name: str = Field(min_length=1, max_length=80)
    department: str = Field(min_length=1, max_length=120)
    title: str = Field(default="Professor", min_length=1, max_length=50)


class ProfileUpdate(BaseModel):
    bio: str | None = Field(default=None, max_length=500)
    avatar_id: UUID | None = None
    banner_media_id: UUID | None = None
    banner_preset: BannerPreset | None = None
    banner_pixels: str | None = Field(default=None, max_length=BANNER_PIXEL_LENGTH)
    birthday: date | None = None
    hide_presence: bool = False
    share_birthday: bool = False
    share_profile_media: bool = True

    @field_validator("birthday")
    @classmethod
    def validate_birthday(cls, value: date | None) -> date | None:
        if value is not None and not date(1900, 1, 1) <= value <= utcnow().date():
            raise ValueError("Birthday must be between 1900 and today")
        return value

    @field_validator("banner_pixels")
    @classmethod
    def validate_banner_pixels(cls, value: str | None) -> str | None:
        if value is not None and not is_valid_banner_pixels(value):
            raise ValueError(
                f"Banner pixels must be {BANNER_PIXEL_COLUMNS} by {BANNER_PIXEL_ROWS} "
                "lowercase hexadecimal palette indices"
            )
        return value

    @model_validator(mode="after")
    def validate_banner(self):
        chosen = sum(
            value is not None
            for value in (self.banner_media_id, self.banner_preset, self.banner_pixels)
        )
        if chosen > 1:
            raise ValueError("Choose either a banner preset, pixel art, or a custom image")
        return self


class ProfileSelf(UserSelf):
    profile_photo_ids: list[UUID]
    banner_media_id: UUID | None
    banner_preset: BannerPreset | None
    banner_pixels: str | None
    birthday: date | None
    hide_presence: bool
    share_birthday: bool
    share_profile_media: bool


class PublicBirthday(BaseModel):
    month: int
    day: int


class PeerProfile(PresenceUserPublic):
    profile_photo_ids: list[UUID]
    banner_media_id: UUID | None
    banner_preset: BannerPreset | None
    banner_pixels: str | None
    birthday: PublicBirthday | None


class StudentSelf(UserSelf):
    degree: str
    department: str
    university_id: str
    national_id_masked: str
