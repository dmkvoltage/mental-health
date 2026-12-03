import asyncio
from collections.abc import AsyncIterator
from contextlib import aclosing
from dataclasses import dataclass
from typing import Any

from app.core.safety import CRISIS_RESPONSE, contains_sensitive_topics
from app.models.chat import ChatMessage, ChatSession, SourceReference
from app.services.knowledge_base import ChatGenerationError, KnowledgeBase


@dataclass(frozen=True, slots=True)
class ChatResult:
    response: str
    sources: list[SourceReference]
    safety_notice: bool


class ChatService:
    def __init__(self, knowledge_base: KnowledgeBase) -> None:
        self._knowledge_base = knowledge_base

    async def reply(self, session: ChatSession, message: str) -> ChatResult:
        safety_notice = contains_sensitive_topics(message)

        async with session.lock:
            user_message = ChatMessage(role="user", content=message)

            if safety_notice:
                answer = CRISIS_RESPONSE
                sources: list[SourceReference] = []
            else:
                answer, sources = await asyncio.to_thread(
                    self._knowledge_base.answer,
                    message,
                    list(session.history),
                )

            session.messages.append(user_message)
            session.history.append((message, answer))
            session.messages.append(ChatMessage(role="assistant", content=answer))
            session.updated_at = session.messages[-1].created_at

        return ChatResult(
            response=answer,
            sources=sources,
            safety_notice=safety_notice,
        )

    async def stream_reply(
        self, session: ChatSession, message: str, *, transcript: str | None = None
    ) -> AsyncIterator[dict[str, Any]]:
        """Commit a turn only after the provider has finished successfully."""
        safety_notice = contains_sensitive_topics(message)
        async with session.lock:
            user_message = ChatMessage(role="user", content=message)
            yield {
                "type": "start",
                "session_id": str(session.session_id),
                "safety_notice": safety_notice,
                "transcript": transcript,
            }
            parts: list[str] = []
            sources: list[SourceReference] = []
            if safety_notice:
                parts.append(CRISIS_RESPONSE)
                yield {"type": "delta", "delta": CRISIS_RESPONSE}
            else:
                async with aclosing(
                    self._knowledge_base.stream_answer(message, list(session.history))
                ) as chunks:
                    async for chunk in chunks:
                        if isinstance(chunk, str):
                            parts.append(chunk)
                            yield {"type": "delta", "delta": chunk}
                        else:
                            sources = chunk
            answer = "".join(parts)
            if not answer.strip():
                raise ChatGenerationError(
                    "Mira returned an empty response. Please try again."
                )
            session.messages.append(user_message)
            session.history.append((message, answer))
            session.messages.append(ChatMessage(role="assistant", content=answer))
            session.updated_at = session.messages[-1].created_at
            yield {
                "type": "done",
                "session_id": str(session.session_id),
                "response": answer,
                "sources": [
                    {"source": source.source, "page": source.page}
                    for source in sources
                ],
                "safety_notice": safety_notice,
                "transcript": transcript,
            }
