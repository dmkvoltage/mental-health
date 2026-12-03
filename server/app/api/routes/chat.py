import asyncio
import json
import logging
from collections.abc import AsyncIterator
from contextlib import aclosing
from uuid import UUID

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile
from fastapi.responses import StreamingResponse

from app.api.dependencies import (
    get_audio_transcription_service,
    get_chat_service,
    get_session_service,
)
from app.api.schemas.chat import (
    MAX_MESSAGE_LENGTH,
    AudioChatResponse,
    ChatRequest,
    ChatResponse,
    SourceDocument,
)
from app.models.chat import ChatSession
from app.services.audio_transcription_service import (
    AudioTranscriptionService,
    TranscriptionError,
)
from app.services.chat_service import ChatResult, ChatService
from app.services.knowledge_base import ChatGenerationError
from app.services.session_service import SessionService

router = APIRouter(prefix="/api/chat", tags=["chat"])
MAX_AUDIO_FILE_BYTES = 20 * 1024 * 1024
AUDIO_CONTENT_TYPES = {
    "aac": "audio/aac",
    "flac": "audio/flac",
    "m4a": "audio/mp4",
    "mp3": "audio/mpeg",
    "mp4": "audio/mp4",
    "mpeg": "audio/mpeg",
    "mpga": "audio/mpeg",
    "ogg": "audio/ogg",
    "wav": "audio/wav",
    "webm": "audio/webm",
}


def _resolve_session(
    session_id: UUID | None, session_service: SessionService
) -> ChatSession:
    if session_id is None:
        return session_service.create()

    session = session_service.get(session_id)
    if session is None:
        raise HTTPException(status_code=404, detail="Chat session not found.")
    return session


def _source_documents(result: ChatResult) -> list[SourceDocument]:
    return [
        SourceDocument(source=source.source, page=source.page)
        for source in result.sources
    ]


async def _reply(
    chat_service: ChatService, session: ChatSession, message: str, reply_to_message_id: UUID | None = None, request_id: UUID | None = None
) -> ChatResult:
    try:
        return await chat_service.reply(session, message, reply_to_message_id=reply_to_message_id, request_id=request_id)
    except ValueError as error:
        raise HTTPException(status_code=422, detail=str(error)) from error
    except ChatGenerationError as error:
        raise HTTPException(status_code=503, detail=str(error)) from error


@router.post("", response_model=ChatResponse)
async def send_message(
    payload: ChatRequest,
    chat_service: ChatService = Depends(get_chat_service),
    session_service: SessionService = Depends(get_session_service),
) -> ChatResponse:
    session = _resolve_session(payload.session_id, session_service)
    result = await _reply(chat_service, session, payload.message, payload.reply_to_message_id, payload.request_id)
    return ChatResponse(
        session_id=session.session_id,
        response=result.response,
        sources=_source_documents(result),
        safety_notice=result.safety_notice,
        user_message_id=result.user_message_id,
        response_message_id=result.response_message_id,
    )


def _stream_response(
    chat_service: ChatService,
    session: ChatSession,
    message: str,
    *,
    transcript: str | None = None,
    reply_to_message_id: UUID | None = None,
    request_id: UUID | None = None,
) -> StreamingResponse:
    try:
        chat_service.validate_reply_target(session, reply_to_message_id)
    except ValueError as error:
        raise HTTPException(status_code=422, detail=str(error)) from error
    async def events() -> AsyncIterator[str]:
        try:
            async with aclosing(
                chat_service.stream_reply(session, message, transcript=transcript, reply_to_message_id=reply_to_message_id, request_id=request_id)
            ) as stream:
                async for event in stream:
                    yield f"data: {json.dumps(event, ensure_ascii=False)}\n\n"
        except ChatGenerationError as error:
            yield f"data: {json.dumps({'type': 'error', 'message': str(error)})}\n\n"
        except Exception:
            # Do not log request text or retrieved document contents.
            logging.getLogger(__name__).error("Chat stream failed unexpectedly")
            yield 'data: {"type":"error","message":"The response was interrupted. Please try again."}\n\n'

    return StreamingResponse(
        events(),
        media_type="text/event-stream",
        headers={"Cache-Control": "no-cache, no-transform", "X-Accel-Buffering": "no"},
    )


@router.post("/stream")
async def stream_message(
    payload: ChatRequest,
    chat_service: ChatService = Depends(get_chat_service),
    session_service: SessionService = Depends(get_session_service),
) -> StreamingResponse:
    session = _resolve_session(payload.session_id, session_service)
    return _stream_response(chat_service, session, payload.message, reply_to_message_id=payload.reply_to_message_id, request_id=payload.request_id)


@router.post("/audio", response_model=AudioChatResponse)
async def send_audio_message(
    audio: UploadFile = File(...),
    session_id: UUID | None = Form(default=None),
    stream: bool = Form(default=False),
    reply_to_message_id: UUID | None = Form(default=None),
    request_id: UUID | None = Form(default=None),
    chat_service: ChatService = Depends(get_chat_service),
    session_service: SessionService = Depends(get_session_service),
    transcription_service: AudioTranscriptionService = Depends(
        get_audio_transcription_service
    ),
) -> AudioChatResponse | StreamingResponse:
    session = (
        session_service.get(session_id)
        if session_id is not None
        else None
    )
    if session_id is not None and session is None:
        await audio.close()
        raise HTTPException(status_code=404, detail="Chat session not found.")

    filename = audio.filename or ""
    extension = filename.rsplit(".", 1)[-1].lower() if "." in filename else ""
    content_type = AUDIO_CONTENT_TYPES.get(extension)
    if content_type is None:
        await audio.close()
        raise HTTPException(
            status_code=415,
            detail="Unsupported audio format. Use WAV, M4A, MP3, OGG, or WebM.",
        )
    if audio.size is not None and audio.size > MAX_AUDIO_FILE_BYTES:
        await audio.close()
        raise HTTPException(
            status_code=413, detail="Audio recordings must be 20 MB or smaller."
        )

    try:
        audio_bytes = await audio.read(MAX_AUDIO_FILE_BYTES + 1)
    finally:
        await audio.close()

    if not audio_bytes:
        raise HTTPException(status_code=422, detail="The audio recording is empty.")
    if len(audio_bytes) > MAX_AUDIO_FILE_BYTES:
        raise HTTPException(
            status_code=413, detail="Audio recordings must be 20 MB or smaller."
        )

    try:
        transcript = await asyncio.to_thread(
            transcription_service.transcribe,
            audio_bytes,
            filename=f"recording.{extension}",
            content_type=content_type,
        )
    except TranscriptionError as error:
        raise HTTPException(
            status_code=502,
            detail="Audio transcription is temporarily unavailable. Please try again.",
        ) from error
    finally:
        del audio_bytes

    transcript = transcript.strip()
    if not transcript:
        raise HTTPException(
            status_code=422,
            detail="No speech was detected. Try recording your message again.",
        )
    if len(transcript) > MAX_MESSAGE_LENGTH:
        raise HTTPException(
            status_code=422,
            detail="The transcript is too long. Please record a shorter message.",
        )

    if session is None:
        session = session_service.create()
    if stream:
        return _stream_response(chat_service, session, transcript, transcript=transcript, reply_to_message_id=reply_to_message_id, request_id=request_id)
    result = await _reply(chat_service, session, transcript, reply_to_message_id, request_id)
    return AudioChatResponse(
        session_id=session.session_id,
        response=result.response,
        sources=_source_documents(result),
        safety_notice=result.safety_notice,
        user_message_id=result.user_message_id,
        response_message_id=result.response_message_id,
        transcript=transcript,
    )
