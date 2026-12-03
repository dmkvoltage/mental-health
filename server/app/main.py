import hashlib
import re
from contextlib import asynccontextmanager
from typing import AsyncIterator

from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from fastapi.middleware.cors import CORSMiddleware

from app.api.routes import chat, health, sessions
from app.core.config import Settings, get_settings
from app.services.audio_transcription_service import AudioTranscriptionService
from app.services.chat_service import ChatService
from app.services.knowledge_base import KnowledgeBase
from app.services.session_service import SessionService, conversation_owner


def build_knowledge_base(settings: Settings) -> KnowledgeBase:
    return KnowledgeBase.load(settings)


def build_audio_transcription_service(settings: Settings) -> AudioTranscriptionService:
    if settings.groq_api_key is None:
        raise RuntimeError("GROQ_API_KEY is required for audio transcription.")
    return AudioTranscriptionService(settings.groq_api_key)


def create_app() -> FastAPI:
    cors_origins = get_settings().cors_origins

    @asynccontextmanager
    async def lifespan(application: FastAPI) -> AsyncIterator[None]:
        settings = get_settings()
        if not settings.groq_api_key:
            raise RuntimeError(
                "GROQ_API_KEY is required. Add it to the environment or the .env file."
            )
        knowledge_base = build_knowledge_base(settings)
        transcription_service = build_audio_transcription_service(settings)
        application.state.session_service = SessionService(settings.chat_database_path)
        application.state.chat_service = ChatService(
            knowledge_base, application.state.session_service
        )
        application.state.audio_transcription_service = transcription_service
        try:
            yield
        finally:
            transcription_service.close()

    application = FastAPI(
        title="Mental Health Chatbot API",
        description="Frontend-independent API for the mental health RAG chatbot.",
        version="1.0.0",
        lifespan=lifespan,
    )

    @application.middleware("http")
    async def scope_conversations(request: Request, call_next):
        key = request.headers.get("X-Conversation-Key", "")
        service = getattr(request.app.state, "session_service", None)
        persistent = service is None or service.is_persistent
        if (
            request.url.path.startswith("/api/")
            and persistent
            and not re.fullmatch(r"[A-Za-z0-9_-]{40,128}", key)
        ):
            return JSONResponse(
                status_code=401,
                content={"detail": "A conversation key is required. Update the client and try again."},
            )
        owner = hashlib.sha256(key.encode()).hexdigest() if key else ""
        token = conversation_owner.set(owner)
        try:
            return await call_next(request)
        finally:
            conversation_owner.reset(token)

    application.add_middleware(
        CORSMiddleware,
        allow_origins=list(cors_origins),
        allow_credentials=False,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    application.include_router(health.router)
    application.include_router(chat.router)
    application.include_router(sessions.router)
    return application


app = create_app()
