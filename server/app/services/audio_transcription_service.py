from groq import APIError, Groq


class TranscriptionError(RuntimeError):
    pass


class AudioTranscriptionService:
    def __init__(self, api_key: str) -> None:
        self._client = Groq(api_key=api_key, max_retries=1)

    def transcribe(
        self,
        audio: bytes,
        *,
        filename: str,
        content_type: str,
    ) -> str:
        try:
            result = self._client.audio.transcriptions.create(
                model="whisper-large-v3-turbo",
                file=(filename, audio, content_type),
            )
        except APIError as error:
            raise TranscriptionError("Audio transcription failed.") from error

        return result.text.strip()

    def close(self) -> None:
        self._client.close()
