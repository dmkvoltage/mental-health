from collections import Counter, defaultdict, deque
from hashlib import sha256
from pathlib import Path

from PyPDF2 import PdfReader
from chromadb.config import Settings as ChromaSettings
from langchain.schema import Document
from langchain.text_splitter import RecursiveCharacterTextSplitter
from langchain_chroma import Chroma

from app.core.config import get_settings
from app.core.embeddings import create_embeddings


def load_pdf_documents(
    directory: Path,
) -> tuple[list[Document], set[str]]:
    """Extract readable PDFs and return filenames that require OCR."""
    documents: list[Document] = []
    skipped_sources: set[str] = set()
    for pdf_path in sorted(directory.glob("*.pdf")):
        print(f"Processing {pdf_path.name}...")
        reader = PdfReader(str(pdf_path))
        text = "\n".join(page.extract_text() or "" for page in reader.pages)
        if not text.strip():
            print(
                f"Warning: no extractable text in '{pdf_path.name}'. "
                "Skipping it; any existing indexed chunks for this file "
                "will be preserved."
            )
            skipped_sources.add(pdf_path.name)
            continue
        documents.append(
            Document(page_content=text, metadata={"source": pdf_path.name})
        )
        print(f"Successfully processed {pdf_path.name}")
    return documents, skipped_sources


def _chunk_id(source: str, content: str, occurrence: int) -> str:
    content_hash = sha256(content.encode("utf-8")).hexdigest()
    identity = f"{source}\0{content_hash}\0{occurrence}"
    return sha256(identity.encode("utf-8")).hexdigest()


def synchronize_vector_store(
    vector_store: Chroma,
    chunks: list[Document],
    protected_sources: set[str] | frozenset[str] = frozenset(),
) -> tuple[int, int, int]:
    existing = vector_store.get(include=["documents", "metadatas"])
    existing_by_content: dict[tuple[str, str], deque[str]] = defaultdict(deque)

    for record_id, content, metadata in zip(
        existing["ids"],
        existing["documents"],
        existing["metadatas"],
        strict=True,
    ):
        if not isinstance(content, str) or not isinstance(metadata, dict):
            continue
        source = metadata.get("source")
        if isinstance(source, str) and source not in protected_sources:
            existing_by_content[(source, content)].append(record_id)

    new_chunks: list[Document] = []
    new_ids: list[str] = []
    occurrences: Counter[tuple[str, str]] = Counter()
    unchanged_count = 0

    for chunk in chunks:
        source = chunk.metadata.get("source")
        if not isinstance(source, str):
            raise ValueError("Every indexed chunk must include a source filename.")

        key = (source, chunk.page_content)
        occurrences[key] += 1
        existing_ids = existing_by_content[key]
        if existing_ids:
            existing_ids.popleft()
            unchanged_count += 1
            continue

        new_chunks.append(chunk)
        new_ids.append(_chunk_id(source, chunk.page_content, occurrences[key]))

    obsolete_ids = [
        record_id
        for record_ids in existing_by_content.values()
        for record_id in record_ids
    ]

    if new_chunks:
        print(f"Embedding {len(new_chunks)} new or changed chunks...")
        vector_store.add_documents(documents=new_chunks, ids=new_ids)
    else:
        print("No new or changed chunks to embed.")
    if obsolete_ids:
        vector_store.delete(ids=obsolete_ids)

    return unchanged_count, len(new_chunks), len(obsolete_ids)


def build_vector_store(data_dir: Path, vector_db_dir: Path) -> None:
    data_dir.mkdir(parents=True, exist_ok=True)
    pdf_paths = sorted(data_dir.glob("*.pdf"))
    if not pdf_paths:
        print(
            f"No PDF documents found in '{data_dir}'. "
            "The existing vector database was left unchanged."
        )
        return

    documents, skipped_sources = load_pdf_documents(data_dir)
    if not documents:
        print(
            "No PDFs with extractable text were found. "
            "The existing vector database was left unchanged."
        )
        return

    print("Loading embedding model...")
    embeddings = create_embeddings(show_progress=True)
    splitter = RecursiveCharacterTextSplitter(
        chunk_size=2000,
        chunk_overlap=500,
        length_function=len,
        separators=["\n\n", "\n", " ", ""],
    )
    chunks = splitter.split_documents(documents)
    print(f"Synchronizing vector database from {len(chunks)} chunks...")
    vector_db_dir.mkdir(parents=True, exist_ok=True)
    vector_store = Chroma(
        embedding_function=embeddings,
        persist_directory=str(vector_db_dir),
        client_settings=ChromaSettings(
            is_persistent=True, anonymized_telemetry=False
        ),
    )
    unchanged, added, removed = synchronize_vector_store(
        vector_store,
        chunks,
        protected_sources=skipped_sources,
    )
    print(
        f"Vector database synchronized: {unchanged} unchanged, "
        f"{added} added, {removed} obsolete chunks removed."
    )
    print(f"Vector database saved to '{vector_db_dir}'.")


def main() -> None:
    settings = get_settings()
    build_vector_store(settings.data_dir, settings.vector_db_dir)


if __name__ == "__main__":
    main()
