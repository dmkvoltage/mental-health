import json
import os
import sqlite3
from collections.abc import Iterator
from contextlib import contextmanager
from contextvars import ContextVar
from datetime import datetime
from pathlib import Path
from uuid import UUID, uuid4

from app.models.chat import ChatMessage, ChatSession, SourceReference
from app.services.conversation_memory import quoted_question

conversation_owner: ContextVar[str] = ContextVar("conversation_owner", default="")


class SessionService:
    """Durable, device-scoped sessions for a single API worker."""

    def __init__(self, database_path: Path | None = None) -> None:
        self._sessions: dict[UUID, ChatSession] = {}
        self._database_path = (
            None if str(database_path) == ":memory:" else database_path
        )
        if self._database_path is not None:
            self._database_path.parent.mkdir(
                parents=True, exist_ok=True, mode=0o700
            )
            descriptor = os.open(
                self._database_path, os.O_CREAT | os.O_RDWR, 0o600
            )
            os.close(descriptor)
            os.chmod(self._database_path, 0o600)
            with self._connect() as connection:
                connection.execute(
                    "CREATE TABLE IF NOT EXISTS sessions "
                    "(session_id TEXT PRIMARY KEY, payload TEXT NOT NULL)"
                )

    @property
    def is_persistent(self) -> bool:
        return self._database_path is not None

    @contextmanager
    def _connect(self) -> Iterator[sqlite3.Connection]:
        connection = sqlite3.connect(str(self._database_path), timeout=15)
        try:
            connection.execute("PRAGMA secure_delete=ON")
            with connection:
                yield connection
        finally:
            connection.close()

    def create(self) -> ChatSession:
        session = ChatSession(
            session_id=uuid4(), owner_hash=conversation_owner.get()
        )
        self.save(session)
        return session

    def save(self, session: ChatSession) -> None:
        if session.owner_hash != conversation_owner.get():
            raise PermissionError("Conversation belongs to another client.")
        if self._database_path is not None:
            payload = {
                "owner_hash": session.owner_hash,
                "created_at": session.created_at.isoformat(),
                "updated_at": session.updated_at.isoformat(),
                "messages": [
                    {
                        "message_id": str(item.message_id),
                        "role": item.role,
                        "content": item.content,
                        "created_at": item.created_at.isoformat(),
                        "reply_to_message_id": (
                            str(item.reply_to_message_id)
                            if item.reply_to_message_id else None
                        ),
                        "sources": [
                            {"source": source.source, "page": source.page}
                            for source in item.sources
                        ],
                        "safety_notice": item.safety_notice,
                    }
                    for item in session.messages
                ],
            }
            with self._connect() as connection:
                connection.execute(
                    "INSERT INTO sessions VALUES (?, ?) "
                    "ON CONFLICT(session_id) DO UPDATE SET payload=excluded.payload",
                    (str(session.session_id), json.dumps(payload, ensure_ascii=False)),
                )
        self._sessions[session.session_id] = session

    def get(self, session_id: UUID) -> ChatSession | None:
        if session_id in self._sessions:
            session = self._sessions[session_id]
            return session if session.owner_hash == conversation_owner.get() else None
        if self._database_path is None:
            return None
        with self._connect() as connection:
            row = connection.execute(
                "SELECT payload FROM sessions WHERE session_id=?", (str(session_id),)
            ).fetchone()
        if row is None:
            return None
        data = json.loads(row[0])
        if data.get("owner_hash", "") != conversation_owner.get():
            return None
        messages = [
            ChatMessage(
                role=item["role"],
                content=item["content"],
                message_id=UUID(item["message_id"]),
                created_at=datetime.fromisoformat(item["created_at"]),
                reply_to_message_id=(
                    UUID(item["reply_to_message_id"])
                    if item["reply_to_message_id"] else None
                ),
                sources=[SourceReference(**source) for source in item["sources"]],
                safety_notice=item["safety_notice"],
            )
            for item in data["messages"]
        ]
        lookup = {item.message_id: item for item in messages}
        history = []
        for user, answer in zip(messages[::2], messages[1::2]):
            question = user.content
            target = lookup.get(user.reply_to_message_id)
            if target:
                question = quoted_question(question, target.role, target.content)
            history.append((question, answer.content))
        session = ChatSession(
            session_id=session_id,
            owner_hash=conversation_owner.get(),
            created_at=datetime.fromisoformat(data["created_at"]),
            updated_at=datetime.fromisoformat(data["updated_at"]),
            messages=messages,
            history=history,
        )
        self._sessions[session_id] = session
        return session

    def list(self) -> list[ChatSession]:
        if self._database_path is not None:
            with self._connect() as connection:
                ids = [
                    UUID(row[0])
                    for row in connection.execute("SELECT session_id FROM sessions")
                ]
            for session_id in ids:
                self.get(session_id)
        return sorted(
            (
                item for item in self._sessions.values()
                if item.owner_hash == conversation_owner.get()
            ),
            key=lambda session: session.updated_at,
            reverse=True,
        )

    def delete(self, session_id: UUID) -> bool:
        if self.get(session_id) is None:
            return False
        found = session_id in self._sessions
        if self._database_path is not None:
            with self._connect() as connection:
                result = connection.execute(
                    "DELETE FROM sessions WHERE session_id=?", (str(session_id),)
                )
                found = found or result.rowcount > 0
        self._sessions.pop(session_id, None)
        return found
