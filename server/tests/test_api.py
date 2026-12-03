import pytest
from fastapi.testclient import TestClient

from app import main as app_module
from app.core.safety import contains_sensitive_topics
from app.models.chat import SourceReference
from app.services.audio_transcription_service import TranscriptionError


class StubAudioTranscriptionService:
    def __init__(self) -> None:
        self.transcript = "I have been feeling overwhelmed."
        self.fail_transcription = False
        self.calls: list[tuple[bytes, str, str]] = []

    def transcribe(
        self,
        audio: bytes,
        *,
        filename: str,
        content_type: str,
    ) -> str:
        self.calls.append((audio, filename, content_type))
        if self.fail_transcription:
            raise TranscriptionError("Audio transcription failed.")
        return self.transcript

    def close(self) -> None:
        pass


class StubKnowledgeBase:
    def __init__(self) -> None:
        self.calls: list[tuple[str, list[tuple[str, str]]]] = []

    def answer(
        self, question: str, chat_history: list[tuple[str, str]]
    ) -> tuple[str, list[SourceReference]]:
        self.calls.append((question, chat_history))
        return "Here is a context-based response.", [
            SourceReference(source="guide.pdf", page=2)
        ]


@pytest.fixture
def api_client(monkeypatch: pytest.MonkeyPatch):
    knowledge_base = StubKnowledgeBase()
    transcription_service = StubAudioTranscriptionService()
    monkeypatch.setenv("GROQ_API_KEY", "test-key")
    monkeypatch.setenv("CHAT_DATABASE_PATH", ":memory:")
    monkeypatch.setattr(
        app_module,
        "build_knowledge_base",
        lambda _: knowledge_base,
    )
    monkeypatch.setattr(
        app_module,
        "build_audio_transcription_service",
        lambda _: transcription_service,
    )

    with TestClient(app_module.app) as client:
        yield client, knowledge_base


def test_chat_creates_and_reuses_session_with_sources(api_client) -> None:
    client, knowledge_base = api_client

    assert client.get("/health").json() == {"status": "ready"}
    assert client.get("/").status_code == 200

    first = client.post("/api/chat", json={"message": "What is stress?"})
    assert first.status_code == 200
    first_data = first.json()
    session_id = first_data["session_id"]
    assert first_data["sources"] == [{"source": "guide.pdf", "page": 2}]

    second = client.post(
        "/api/chat",
        json={"session_id": session_id, "message": "Can you explain more?"},
    )
    assert second.status_code == 200
    assert knowledge_base.calls[1][1] == [
        ("What is stress?", "Here is a context-based response.")
    ]

    history = client.get(f"/api/sessions/{session_id}")
    assert history.status_code == 200
    assert history.json()["message_count"] == 4
    assert len(client.get("/api/sessions").json()) == 1


def test_crisis_message_bypasses_model_and_session_can_be_deleted(api_client) -> None:
    client, knowledge_base = api_client
    session_id = client.post("/api/sessions").json()["session_id"]

    result = client.post(
        "/api/chat",
        json={"session_id": session_id, "message": "I want to kill myself"},
    )
    assert result.status_code == 200
    assert result.json()["safety_notice"] is True
    assert "local emergency services" in result.json()["response"]
    assert knowledge_base.calls == []

    exported = client.get(f"/api/sessions/{session_id}/export")
    assert exported.status_code == 200
    assert exported.content.startswith(b"%PDF")

    deleted = client.delete(f"/api/sessions/{session_id}")
    assert deleted.status_code == 204
    assert client.get(f"/api/sessions/{session_id}").status_code == 404


def test_chat_rejects_blank_messages_and_unknown_sessions(api_client) -> None:
    client, _ = api_client

    assert contains_sensitive_topics("I enjoy learning new skills") is False
    assert client.post("/api/chat", json={"message": "   "}).status_code == 422
    assert (
        client.post(
            "/api/chat",
            json={
                "session_id": "00000000-0000-0000-0000-000000000001",
                "message": "Hello",
            },
        ).status_code
        == 404
    )


def test_audio_chat_transcribes_and_uses_the_existing_session_flow(api_client) -> None:
    client, knowledge_base = api_client
    transcription_service = client.app.state.audio_transcription_service

    response = client.post(
        "/api/chat/audio",
        files={"audio": ("voice.wav", b"wav audio bytes", "audio/wav")},
    )

    assert response.status_code == 200
    assert response.json()["transcript"] == "I have been feeling overwhelmed."
    assert response.json()["sources"] == [{"source": "guide.pdf", "page": 2}]
    assert transcription_service.calls == [
        (b"wav audio bytes", "recording.wav", "audio/wav")
    ]
    assert knowledge_base.calls[0][0] == "I have been feeling overwhelmed."

    session_id = response.json()["session_id"]
    history = client.get(f"/api/sessions/{session_id}").json()
    assert history["messages"][0]["content"] == "I have been feeling overwhelmed."


def test_audio_chat_preserves_crisis_safety_and_rejects_invalid_audio(api_client):
    client, knowledge_base = api_client
    transcription_service = client.app.state.audio_transcription_service
    transcription_service.transcript = "I want to kill myself"

    crisis = client.post(
        "/api/chat/audio",
        files={"audio": ("voice.wav", b"wav audio bytes", "audio/wav")},
    )
    assert crisis.status_code == 200
    assert crisis.json()["safety_notice"] is True
    assert knowledge_base.calls == []

    unsupported = client.post(
        "/api/chat/audio",
        files={"audio": ("voice.txt", b"not audio", "text/plain")},
    )
    assert unsupported.status_code == 415

    empty = client.post(
        "/api/chat/audio",
        files={"audio": ("empty.wav", b"", "audio/wav")},
    )
    assert empty.status_code == 422

    transcription_service.transcript = "   "
    sessions_before = client.get("/api/sessions").json()
    no_speech = client.post(
        "/api/chat/audio",
        files={"audio": ("silent.wav", b"wav audio bytes", "audio/wav")},
    )
    assert no_speech.status_code == 422
    assert client.get("/api/sessions").json() == sessions_before


def test_audio_chat_rejects_oversized_recordings(api_client, monkeypatch) -> None:
    from app.api.routes import chat as chat_route

    client, _ = api_client
    monkeypatch.setattr(chat_route, "MAX_AUDIO_FILE_BYTES", 4)

    response = client.post(
        "/api/chat/audio",
        files={"audio": ("voice.wav", b"too large", "audio/wav")},
    )

    assert response.status_code == 413


def test_audio_chat_does_not_transcribe_unknown_session(api_client) -> None:
    client, _ = api_client
    transcription_service = client.app.state.audio_transcription_service

    response = client.post(
        "/api/chat/audio",
        data={"session_id": "00000000-0000-0000-0000-000000000001"},
        files={"audio": ("voice.wav", b"wav audio bytes", "audio/wav")},
    )

    assert response.status_code == 404
    assert transcription_service.calls == []


def test_audio_chat_reports_transcription_provider_failure(api_client) -> None:
    client, _ = api_client
    transcription_service = client.app.state.audio_transcription_service
    transcription_service.fail_transcription = True

    response = client.post(
        "/api/chat/audio",
        files={"audio": ("voice.wav", b"wav audio bytes", "audio/wav")},
    )

    assert response.status_code == 502
    assert "temporarily unavailable" in response.json()["detail"]


@pytest.mark.parametrize("audio_request", [False, True])
def test_chat_provider_failure_returns_503_and_does_not_duplicate_history(
    api_client, monkeypatch: pytest.MonkeyPatch, audio_request: bool,
) -> None:
    from app.services.knowledge_base import ChatGenerationError

    client, knowledge_base = api_client
    session_id = client.post("/api/sessions").json()["session_id"]
    original_answer = knowledge_base.answer

    def fail_answer(*args):
        raise ChatGenerationError("The chat service is temporarily unavailable. Please try again shortly.")

    monkeypatch.setattr(knowledge_base, "answer", fail_answer)
    if audio_request:
        response = client.post(
            "/api/chat/audio", data={"session_id": session_id},
            files={"audio": ("voice.wav", b"audio bytes", "audio/wav")},
        )
    else:
        response = client.post("/api/chat", json={"session_id": session_id, "message": "What is stress?"})
    assert response.status_code == 503
    assert "temporarily unavailable" in response.json()["detail"]
    history = client.get(f"/api/sessions/{session_id}").json()
    assert history["messages"] == []

    monkeypatch.setattr(knowledge_base, "answer", original_answer)
    retry = client.post("/api/chat", json={"session_id": session_id, "message": "What is stress?"})
    assert retry.status_code == 200
    history = client.get(f"/api/sessions/{session_id}").json()
    assert len(history["messages"]) == 2
    assert knowledge_base.calls[-1][1] == []
