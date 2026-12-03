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
    monkeypatch.setattr(langchain_groq, "ChatGroq", lambda **kwargs: object())
    chain = object()
    monkeypatch.setattr(
        ConversationalRetrievalChain, "from_llm", lambda **kwargs: chain
    )

    loaded = knowledge_base.KnowledgeBase.load(settings)

    assert loaded._chain is chain
