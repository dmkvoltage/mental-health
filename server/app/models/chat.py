import asyncio
from dataclasses import dataclass, field
from datetime import datetime, timezone
from typing import Literal
from uuid import UUID, uuid4

ChatRole = Literal["user", "assistant"]


@dataclass(slots=True)
class ChatMessage:
    role: ChatRole
    content: str
    created_at: datetime = field(default_factory=lambda: datetime.now(timezone.utc))
    message_id: UUID = field(default_factory=uuid4)
    reply_to_message_id: UUID | None = None
    sources: list["SourceReference"] = field(default_factory=list)
    safety_notice: bool = False


@dataclass(slots=True)
class ChatSession:
    session_id: UUID
    owner_hash: str = ""
    created_at: datetime = field(default_factory=lambda: datetime.now(timezone.utc))
    updated_at: datetime = field(default_factory=lambda: datetime.now(timezone.utc))
    messages: list[ChatMessage] = field(default_factory=list)
    history: list[tuple[str, str]] = field(default_factory=list)
    lock: asyncio.Lock = field(default_factory=asyncio.Lock, repr=False)


@dataclass(frozen=True, slots=True)
class SourceReference:
    source: str
    page: int | None = None
