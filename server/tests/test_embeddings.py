import pytest
import langchain_huggingface

from app.core.config import get_settings
from app.core.embeddings import (
    VECTOR_DB_DIRECTORY_NAME,
    create_embeddings,
)


def test_create_embeddings_uses_normalized_bge_model(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    captured: dict[str, object] = {}

    def fake_embeddings(**kwargs: object) -> object:
        captured.update(kwargs)
        return object()

    monkeypatch.setattr(
        langchain_huggingface,
        "HuggingFaceEmbeddings",
        fake_embeddings,
    )

    create_embeddings(show_progress=True)

    assert captured == {
        "model_name": "BAAI/bge-base-en-v1.5",
        "encode_kwargs": {"normalize_embeddings": True},
        "show_progress": True,
    }


def test_bge_uses_a_separate_vector_database_directory() -> None:
    assert get_settings().vector_db_dir.name == VECTOR_DB_DIRECTORY_NAME
