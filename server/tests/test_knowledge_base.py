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
