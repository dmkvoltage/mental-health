from pathlib import Path

import pytest

from app.core.config import Settings
from app.services import knowledge_base


def test_knowledge_base_rejects_an_empty_vector_index(
    tmp_path: Path,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    vector_db_dir = tmp_path / "vector_db"
    vector_db_dir.mkdir()
    (vector_db_dir / "chroma.sqlite3").touch()
    settings = Settings(
        groq_api_key="test-key",
        cors_origins=(),
        data_dir=tmp_path,
        vector_db_dir=vector_db_dir,
    )
    monkeypatch.setattr(knowledge_base, "create_embeddings", lambda: None)

    with pytest.raises(RuntimeError, match="vector database is empty"):
        knowledge_base.KnowledgeBase.load(settings)


def test_knowledge_base_reads_persisted_vectors(
    tmp_path: Path,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    from chromadb import PersistentClient
    from chromadb.config import Settings as ChromaSettings
    from langchain.chains import ConversationalRetrievalChain
    import langchain_groq

    vector_db_dir = tmp_path / "vectors"
    client = PersistentClient(
        path=str(vector_db_dir),
        settings=ChromaSettings(anonymized_telemetry=False),
    )
    client.get_or_create_collection("langchain").add(
        ids=["saved-chunk"],
        documents=["Persisted document text."],
        embeddings=[[1.0, 0.0, 0.0]],
    )
    settings = Settings(
        groq_api_key="test-key",
        cors_origins=(),
        data_dir=tmp_path,
        vector_db_dir=vector_db_dir,
    )
    monkeypatch.setattr(knowledge_base, "create_embeddings", lambda: None)
    captured = {}

    def fake_model(**kwargs):
        captured.update(kwargs)
        return object()

    monkeypatch.setattr(langchain_groq, "ChatGroq", fake_model)
    chain = object()
    monkeypatch.setattr(
        ConversationalRetrievalChain, "from_llm", lambda **kwargs: chain
    )

    loaded = knowledge_base.KnowledgeBase.load(settings)

    assert loaded._chain is chain
    assert captured["model"] == settings.groq_model
    assert captured["groq_api_key"] == "test-key"


def test_groq_model_can_be_configured(monkeypatch: pytest.MonkeyPatch) -> None:
    from app.core.config import DEFAULT_GROQ_MODEL, get_settings

    monkeypatch.delenv("GROQ_MODEL", raising=False)
    assert get_settings().groq_model == DEFAULT_GROQ_MODEL
    monkeypatch.setenv("GROQ_MODEL", "custom-groq-model")
    assert get_settings().groq_model == "custom-groq-model"


def test_groq_failure_is_translated_without_leaking_chat_content(caplog) -> None:
    import httpx
    from groq import NotFoundError

    request = httpx.Request("POST", "https://api.groq.com/openai/v1/chat/completions")
    response = httpx.Response(404, request=request)

    class FailingChain:
        def invoke(self, inputs):
            raise NotFoundError(
                "model is unavailable", response=response,
                body={"error": {"code": "model_not_found"}},
            )

    base = knowledge_base.KnowledgeBase(FailingChain(), model_name="missing-model")
    with pytest.raises(
        knowledge_base.ChatGenerationError, match="temporarily unavailable"
    ):
        base.answer("a private reflection", [])
    assert "missing-model" in caplog.text
    assert "a private reflection" not in caplog.text
