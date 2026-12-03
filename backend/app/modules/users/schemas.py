from datetime import date
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field, field_validator, model_validator

from app.core.security import utcnow, valid_iranian_national_id
from app.modules.common import PresenceUserPublic, UserSelf

BannerPreset = Literal["blue_hour", "night_study", "terracotta", "garden", "paper"]


class StudentRegistration(BaseModel):
    first_name: str = Field(min_length=1, max_length=80)
    last_name: str = Field(min_length=1, max_length=80)
    national_id: str
    degree: Literal["BSc", "MSc", "PhD", "other"]
    department: str = Field(min_length=1, max_length=120)
    university_id: str = Field(min_length=1, max_length=50)

    @field_validator("national_id")
    @classmethod
    def validate_national_id(cls, value: str) -> str:
        if not valid_iranian_national_id(value):
            raise ValueError("Invalid Iranian National ID checksum")
        return value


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

    @model_validator(mode="after")
    def validate_banner(self):
        if self.banner_media_id is not None and self.banner_preset is not None:
            raise ValueError("Choose either a banner preset or a custom image")
        return self


class ProfileSelf(UserSelf):
    profile_photo_ids: list[UUID]
    banner_media_id: UUID | None
    banner_preset: BannerPreset | None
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
    birthday: PublicBirthday | None


class StudentSelf(UserSelf):
    degree: str
    department: str
    university_id: str
    national_id_masked: str
