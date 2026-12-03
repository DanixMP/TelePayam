from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, Field, model_validator

from app.modules.common import ORMModel


class PollCreate(BaseModel):
    question: str = Field(min_length=1, max_length=300)
    options: list[str] = Field(min_length=2, max_length=10)
    multiple_choice: bool = False

    @model_validator(mode="after")
    def validate_options(self):
        cleaned = [item.strip() for item in self.options]
        if any(not item or len(item) > 100 for item in cleaned):
            raise ValueError("Poll options must contain 1 to 100 characters")
        if len({item.casefold() for item in cleaned}) != len(cleaned):
            raise ValueError("Poll options must be unique")
        self.options = cleaned
        return self


class MessageCreate(BaseModel):
    client_msg_id: str = Field(min_length=1, max_length=64)
    type: str = Field(default="text", max_length=30)
    body: str | None = Field(default=None, max_length=20_000)
    entities: list[dict] = Field(default_factory=list)
    reply_to_id: UUID | None = None
    forward_from: dict | None = None
    attachment_ids: list[UUID] = Field(default_factory=list, max_length=10)
    silent: bool = False
    scheduled_for: datetime | None = None
    poll: PollCreate | None = None

    @model_validator(mode="after")
    def validate_type_payload(self):
        if self.type == "poll" and not self.poll and not self.forward_from:
            raise ValueError("Poll messages require poll data")
        if self.poll and self.type != "poll":
            raise ValueError("Poll data is only valid for poll messages")
        return self


class MessageEdit(BaseModel):
    body: str = Field(max_length=20_000)
    entities: list[dict] = Field(default_factory=list)


class ReactionCreate(BaseModel):
    emoji: str = Field(min_length=1, max_length=32)


class ReadUpdate(BaseModel):
    seq: int = Field(ge=0)


class PollVoteUpdate(BaseModel):
    option_indexes: list[int] = Field(min_length=1, max_length=10)


class PollOut(BaseModel):
    question: str
    options: list[str]
    multiple_choice: bool
    closed_at: datetime | None
    vote_counts: list[int]


class MessageOut(BaseModel):
    id: UUID
    conversation_id: UUID
    seq: int
    sender_id: UUID
    client_msg_id: str
    type: str
    body: str | None
    entities: list
    reply_to_id: UUID | None
    forward_from: dict | None
    silent: bool
    attachment_ids: list[UUID] = Field(default_factory=list)
    reactions: dict[str, int] = Field(default_factory=dict)
    # emoji -> ids of the users who chose it. Lets every client tell which
    # reaction is its own and who reacted. Left empty when a message has more
    # than REACTION_USERS_LIMIT reactions (the receipts endpoint is then the
    # source of truth).
    reaction_users: dict[str, list[UUID]] = Field(default_factory=dict)
    poll: PollOut | None = None
    edited_at: datetime | None
    deleted_at: datetime | None
    created_at: datetime


class ReceiptUser(ORMModel):
    id: UUID
    first_name: str | None
    last_name: str | None
    handle: str | None
    avatar_id: UUID | None


class MessageReaderOut(BaseModel):
    user: ReceiptUser
    read_at: datetime | None = None
    emoji: str | None = None


class MessageReactionOut(BaseModel):
    user: ReceiptUser
    emoji: str
    # When this user chose the reaction (not when they read the message).
    reacted_at: datetime


class MessageReceiptsOut(BaseModel):
    my_reaction: str | None = None
    # False for channels and very large groups, where read lists are not exposed.
    available: bool = True
    # Only filled for the sender of the message: nobody else may see who read it.
    readers: list[MessageReaderOut] = Field(default_factory=list)
    # Who reacted with what; visible to every member (not in channels).
    reactions_available: bool = True
    reactions: list[MessageReactionOut] = Field(default_factory=list)
