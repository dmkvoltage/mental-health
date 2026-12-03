from pathlib import Path

import pytest
from langchain.schema import Document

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
        }
    )
    chunks = [_chunk("unchanged"), _chunk("updated content")]

    result = synchronize_vector_store(vector_store, chunks)

    assert result == (1, 1, 3)
    assert len(vector_store.add_calls) == 1
    assert vector_store.add_calls[0][0] == [_chunk("updated content")]
    assert vector_store.deleted_ids == [
        "duplicate-id",
        "old-content-id",
        "removed-source-id",
    ]

    second_result = synchronize_vector_store(vector_store, chunks)

    assert second_result == (2, 0, 0)
    assert len(vector_store.add_calls) == 1


def test_pdf_without_extractable_text_is_not_indexed(
    tmp_path: Path,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    class EmptyPage:
        @staticmethod
        def extract_text() -> str:
            return ""

    class EmptyReader:
        pages = [EmptyPage()]

    pdf_path = tmp_path / "scanned.pdf"
    pdf_path.touch()
    monkeypatch.setattr(
        "scripts.build_vector_store.PdfReader",
        lambda _: EmptyReader(),
    )

    with pytest.raises(ValueError, match="No extractable text"):
        load_pdf_documents(tmp_path)
