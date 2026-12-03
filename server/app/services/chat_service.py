import asyncio
from collections.abc import AsyncIterator
from contextlib import aclosing
from dataclasses import dataclass
from typing import Any
from uuid import UUID, uuid4

from app.services.session_service import SessionService
from app.services.conversation_memory import quoted_question

from app.core.safety import CRISIS_RESPONSE, contains_sensitive_topics
from app.models.chat import ChatMessage, ChatSession, SourceReference
from app.services.knowledge_base import ChatGenerationError, KnowledgeBase


@dataclass(frozen=True, slots=True)
class ChatResult:
    response: str
    sources: list[SourceReference]
    safety_notice: bool
    user_message_id: UUID | None = None
    response_message_id: UUID | None = None


class ChatService:
    def __init__(self, knowledge_base: KnowledgeBase, sessions: SessionService | None = None) -> None:
        self._knowledge_base = knowledge_base
        self._sessions = sessions

    @staticmethod
    def validate_reply_target(session: ChatSession, reply_to_message_id: UUID | None) -> ChatMessage | None:
        if reply_to_message_id is None:
            return None
        target = next((item for item in session.messages if item.message_id == reply_to_message_id), None)
        if target is None:
            raise ValueError("The quoted message does not belong to this conversation.")
        return target

    @staticmethod
    def _existing(session: ChatSession, message: str, request_id: UUID | None, reply_to_message_id: UUID | None):
        if request_id is None:
            return None
        for index, item in enumerate(session.messages):
            if item.message_id != request_id:
                continue
            if item.role != "user" or item.content != message or item.reply_to_message_id != reply_to_message_id:
                raise ValueError("This request ID was already used for a different message.")
            assistant = session.messages[index + 1]
            return ChatResult(assistant.content, assistant.sources, assistant.safety_notice, item.message_id, assistant.message_id)
        return None

    def _question(self, session: ChatSession, message: str, reply_to_message_id: UUID | None) -> str:
        target = self.validate_reply_target(session, reply_to_message_id)
        return quoted_question(message, target.role, target.content) if target else message

    def _commit(self, session: ChatSession, user: ChatMessage, assistant: ChatMessage, question: str) -> None:
        previous_update = session.updated_at
        session.messages.extend([user, assistant])
        session.history.append((question, assistant.content))
        session.updated_at = assistant.created_at
        try:
            if self._sessions is not None:
                self._sessions.save(session)
        except Exception:
            del session.messages[-2:]
            session.history.pop()
            session.updated_at = previous_update
            raise

    async def reply(self, session: ChatSession, message: str, *, reply_to_message_id: UUID | None = None, request_id: UUID | None = None) -> ChatResult:
        safety_notice = contains_sensitive_topics(message)

        async with session.lock:
            existing = self._existing(session, message, request_id, reply_to_message_id)
            if existing:
                return existing
            question = self._question(session, message, reply_to_message_id)
            user_message = ChatMessage(role="user", content=message, reply_to_message_id=reply_to_message_id, message_id=request_id or uuid4())

            if safety_notice:
                answer = CRISIS_RESPONSE
                sources: list[SourceReference] = []
            else:
                answer, sources = await asyncio.to_thread(
                    self._knowledge_base.answer,
                    question,
                    list(session.history),
                )

            assistant = ChatMessage(role="assistant", content=answer, sources=sources, safety_notice=safety_notice)
            self._commit(session, user_message, assistant, question)

        return ChatResult(
            response=answer,
            sources=sources,
            safety_notice=safety_notice,
            user_message_id=user_message.message_id,
            response_message_id=assistant.message_id,
        )

    async def stream_reply(
        self, session: ChatSession, message: str, *, transcript: str | None = None,
        reply_to_message_id: UUID | None = None, request_id: UUID | None = None
    ) -> AsyncIterator[dict[str, Any]]:
        """Commit a turn only after the provider has finished successfully."""
        safety_notice = contains_sensitive_topics(message)
        async with session.lock:
            existing = self._existing(session, message, request_id, reply_to_message_id)
            if existing:
                common = {"session_id": str(session.session_id), "user_message_id": str(existing.user_message_id),
                          "response_message_id": str(existing.response_message_id), "safety_notice": existing.safety_notice,
                          "transcript": transcript}
                yield {"type": "start", **common}
                yield {"type": "delta", "delta": existing.response}
                yield {"type": "done", **common, "response": existing.response,
                       "sources": [{"source": item.source, "page": item.page} for item in existing.sources]}
                return
            question = self._question(session, message, reply_to_message_id)
            user_message = ChatMessage(role="user", content=message, reply_to_message_id=reply_to_message_id, message_id=request_id or uuid4())
            response_message_id = uuid4()
            yield {
                "type": "start",
                "user_message_id": str(user_message.message_id),
                "response_message_id": str(response_message_id),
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
                    self._knowledge_base.stream_answer(question, list(session.history))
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
            assistant = ChatMessage(role="assistant", content=answer, message_id=response_message_id,
                                    sources=sources, safety_notice=safety_notice)
            self._commit(session, user_message, assistant, question)
            yield {
                "type": "done",
                "user_message_id": str(user_message.message_id),
                "response_message_id": str(response_message_id),
                "session_id": str(session.session_id),
                "response": answer,
                "sources": [
                    {"source": source.source, "page": source.page}
                    for source in sources
                ],
                "safety_notice": safety_notice,
                "transcript": transcript,
            }
