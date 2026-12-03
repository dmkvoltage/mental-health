from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel
from app.api.schemas.chat import SourceDocument


class MessageResponse(BaseModel):
    role: Literal["user", "assistant"]
    content: str
    created_at: datetime
    message_id: UUID
    reply_to_message_id: UUID | None = None
    sources: list[SourceDocument] = []
    safety_notice: bool = False


class SessionSummary(BaseModel):
    session_id: UUID
    created_at: datetime
    updated_at: datetime
    message_count: int


class SessionDetail(SessionSummary):
    messages: list[MessageResponse]
