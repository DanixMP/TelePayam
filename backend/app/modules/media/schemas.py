from datetime import datetime
from uuid import UUID

from pydantic import BaseModel

from app.modules.common import ORMModel


class MediaOut(ORMModel):
    id: UUID
    kind: str
    mime: str
    size: int
    original_name: str | None
    width: int | None
    height: int | None
    duration: float | None
    thumb_path: str | None
    blurhash: str | None
    status: str
    created_at: datetime
    waveform: list[int] | None = None
    # Voice notes only, filled by the metadata endpoint. For the sender it means
    # somebody else has played it; for everyone else, that they have.
    listened: bool = False


class ListenOut(BaseModel):
    listened: bool
