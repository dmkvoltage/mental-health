from types import SimpleNamespace

from app.services import audio_transcription_service


def test_transcriber_sends_bytes_to_groq_without_writing_a_file(
    monkeypatch,
) -> None:
    calls: dict[str, object] = {}

    class StubTranscriptionEndpoint:
        def create(self, **kwargs):
            calls.update(kwargs)
            return SimpleNamespace(text="  Transcript text.  ")

    class StubGroq:
        def __init__(self, *, api_key: str, max_retries: int) -> None:
            calls["api_key"] = api_key
            calls["max_retries"] = max_retries
            self.audio = SimpleNamespace(
                transcriptions=StubTranscriptionEndpoint()
            )

        def close(self) -> None:
            calls["closed"] = True

    monkeypatch.setattr(audio_transcription_service, "Groq", StubGroq)
    service = audio_transcription_service.AudioTranscriptionService("test-key")

    transcript = service.transcribe(
        b"voice bytes",
        filename="recording.wav",
        content_type="audio/wav",
    )
    service.close()

    assert transcript == "Transcript text."
    assert calls["api_key"] == "test-key"
    assert calls["max_retries"] == 1
    assert calls["model"] == "whisper-large-v3-turbo"
    assert calls["file"] == ("recording.wav", b"voice bytes", "audio/wav")
    assert calls["closed"] is True
