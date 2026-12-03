from __future__ import annotations

from typing import TYPE_CHECKING

if TYPE_CHECKING:
    from langchain_huggingface import HuggingFaceEmbeddings

EMBEDDING_MODEL_NAME = "BAAI/bge-base-en-v1.5"
VECTOR_DB_DIRECTORY_NAME = "vector_db_baai_bge_base_en_v1_5"


def create_embeddings(*, show_progress: bool = False) -> HuggingFaceEmbeddings:
    from langchain_huggingface import HuggingFaceEmbeddings

    return HuggingFaceEmbeddings(
        model_name=EMBEDDING_MODEL_NAME,
        encode_kwargs={"normalize_embeddings": True},
        show_progress=show_progress,
    )
