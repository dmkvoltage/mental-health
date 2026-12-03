import subprocess
import sys
from pathlib import Path

import pytest
from langchain.schema import Document

from scripts import build_vector_store as builder
from scripts.build_vector_store import load_pdf_documents, synchronize_vector_store


class InMemoryVectorStore:
    def __init__(self, records: dict[str, Document]) -> None:
        self.records = records
        self.add_calls: list[tuple[list[Document], list[str]]] = []
        self.deleted_ids: list[str] = []

    def get(self, *, include: list[str]) -> dict[str, list]:
        assert include == ["documents", "metadatas"]
        return {
            "ids": list(self.records),
            "documents": [
                document.page_content for document in self.records.values()
            ],
            "metadatas": [document.metadata for document in self.records.values()],
        }

    def add_documents(self, *, documents: list[Document], ids: list[str]) -> None:
        self.add_calls.append((documents, ids))
        for document, record_id in zip(documents, ids, strict=True):
            self.records[record_id] = document

    def delete(self, *, ids: list[str]) -> None:
        self.deleted_ids.extend(ids)
        for record_id in ids:
            del self.records[record_id]


def _chunk(text: str, source: str = "guide.pdf") -> Document:
    return Document(page_content=text, metadata={"source": source})


def test_synchronization_reuses_chunks_and_removes_duplicates_and_stale_sources() -> None:
    vector_store = InMemoryVectorStore(
        {
            "kept-id": _chunk("unchanged"),
            "duplicate-id": _chunk("unchanged"),
            "old-content-id": _chunk("old content"),
            "removed-source-id": _chunk("removed source", "removed.pdf"),
            "preserved-scanned-id": _chunk("old scanned content", "scanned.pdf"),
        }
    )
    chunks = [_chunk("unchanged"), _chunk("updated content")]

    result = synchronize_vector_store(
        vector_store,
        chunks,
        protected_sources={"scanned.pdf"},
    )

    assert result == (1, 1, 3)
    assert len(vector_store.add_calls) == 1
    assert vector_store.add_calls[0][0] == [_chunk("updated content")]
    assert vector_store.deleted_ids == [
        "duplicate-id",
        "old-content-id",
        "removed-source-id",
    ]
    assert "preserved-scanned-id" in vector_store.records

    second_result = synchronize_vector_store(
        vector_store,
        chunks,
        protected_sources={"scanned.pdf"},
    )

    assert second_result == (2, 0, 0)
    assert len(vector_store.add_calls) == 1


def test_pdf_without_extractable_text_is_skipped_for_ocr(
    tmp_path: Path,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    class Page:
        def __init__(self, text: str) -> None:
            self.text = text

        def extract_text(self) -> str:
            return self.text

    class Reader:
        def __init__(self, path: str) -> None:
            text = "" if "scanned" in path else "Readable document text."
            self.pages = [Page(text)]

    (tmp_path / "readable.pdf").touch()
    (tmp_path / "scanned.pdf").touch()
    monkeypatch.setattr(
        "scripts.build_vector_store.PdfReader",
        Reader,
    )

    documents, skipped_sources = load_pdf_documents(tmp_path)

    assert [document.metadata["source"] for document in documents] == [
        "readable.pdf"
    ]
    assert skipped_sources == {"scanned.pdf"}


def test_builder_persists_chunks_for_another_process(
    tmp_path: Path,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    class FakeEmbeddings:
        def embed_documents(self, texts: list[str]) -> list[list[float]]:
            return [[1.0, 0.0, 0.0] for _ in texts]

    data_dir = tmp_path / "data"
    data_dir.mkdir()
    (data_dir / "guide.pdf").touch()
    monkeypatch.setattr(builder, "create_embeddings", lambda **kwargs: FakeEmbeddings())
    monkeypatch.setattr(
        builder,
        "load_pdf_documents",
        lambda directory: ([_chunk("Persisted document text.")], set()),
    )
    vector_db_dir = tmp_path / "vectors"

    builder.build_vector_store(data_dir, vector_db_dir)

    result = subprocess.run(
        [
            sys.executable,
            "-c",
            "import sys; from chromadb import PersistentClient; "
            "from chromadb.config import Settings; "
            "client = PersistentClient(path=sys.argv[1], "
            "settings=Settings(anonymized_telemetry=False)); "
            "records = client.get_collection('langchain').get(); "
            "assert records['documents'] == ['Persisted document text.']",
            str(vector_db_dir),
        ],
        capture_output=True,
        text=True,
        timeout=30,
    )
    assert result.returncode == 0, result.stdout + result.stderr
