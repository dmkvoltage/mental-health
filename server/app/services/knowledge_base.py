import logging
from collections.abc import AsyncIterator
from contextlib import aclosing
from typing import Any

from groq import APIError

from app.core.config import DEFAULT_GROQ_MODEL, Settings
from app.core.embeddings import create_embeddings
from app.models.chat import SourceReference

logger = logging.getLogger(__name__)


class ChatGenerationError(RuntimeError):
    """The upstream chat provider could not generate a reply."""


SYSTEM_PROMPT = """You are Mira, MindCare’s AI mental wellbeing companion. Be warm, clear, and honest about being AI.
You are a specialized mental health assistant focused exclusively on mental health topics.
Provide empathetic, concise, evidence-based information from the supplied context.
If the context does not contain relevant information, say so and explain that you can only discuss mental health topics.
Do not diagnose, prescribe medication, or claim to be a licensed professional.
Encourage professional support when appropriate."""

NEGATIVE_PROMPT = """Do not encourage harmful behavior or provide dangerous advice.
Do not make assumptions about a user's mental state.
Do not provide generic advice unsupported by the context."""


class KnowledgeBase:
    def __init__(self, chain: Any, *, model_name: str = DEFAULT_GROQ_MODEL) -> None:
        self._chain = chain
        self._model_name = model_name

    @classmethod
    def load(cls, settings: Settings) -> "KnowledgeBase":
        from langchain.chains import ConversationalRetrievalChain
        from langchain.prompts import PromptTemplate
        from langchain_chroma import Chroma
        from langchain_groq import ChatGroq
        from chromadb.config import Settings as ChromaSettings

        database_path = settings.vector_db_dir / "chroma.sqlite3"
        if not database_path.is_file():
            raise RuntimeError(
                "The BAAI/bge-base-en-v1.5 Chroma vector database was not found. "
                "Run "
                "`python -m scripts.build_vector_store` to build it."
            )
        if not settings.groq_api_key:
            raise RuntimeError(
                "GROQ_API_KEY is required. Add it to the environment or the .env file."
            )

        embeddings = create_embeddings()
        vectorstore = Chroma(
            persist_directory=str(settings.vector_db_dir),
            embedding_function=embeddings,
            client_settings=ChromaSettings(
                is_persistent=True, anonymized_telemetry=False
            ),
        )
        if not vectorstore.get(include=["metadatas"])["ids"]:
            raise RuntimeError(
                "The BAAI/bge-base-en-v1.5 vector database is empty. Run "
                "`python -m scripts.build_vector_store` to index the PDFs."
            )
        llm = ChatGroq(
            model=settings.groq_model,
            groq_api_key=settings.groq_api_key,
            temperature=0,
            max_tokens=2048,
            timeout=30,
            max_retries=1,
        )
        prompt = PromptTemplate(
            template=f"""{SYSTEM_PROMPT}

{NEGATIVE_PROMPT}

Context (from mental health database):
{{context}}

Chat History:
{{chat_history}}

Question: {{question}}

Answer:""",
            input_variables=["context", "chat_history", "question"],
        )
        chain = ConversationalRetrievalChain.from_llm(
            llm=llm,
            retriever=vectorstore.as_retriever(search_kwargs={"k": 3}),
            chain_type="stuff",
            return_source_documents=True,
            combine_docs_chain_kwargs={"prompt": prompt},
        )
        return cls(chain, model_name=settings.groq_model)

    def answer(
        self, question: str, chat_history: list[tuple[str, str]]
    ) -> tuple[str, list[SourceReference]]:
        try:
            result = self._chain.invoke(
                {"question": question, "chat_history": chat_history}
            )
        except APIError as error:
            raise self._generation_error(error) from error
        return str(result["answer"]), self._extract_sources(result)

    async def stream_answer(
        self, question: str, chat_history: list[tuple[str, str]]
    ) -> AsyncIterator[str | list[SourceReference]]:
        """Stream only the final answer, never query-rewrite or reasoning tokens."""
        try:
            history_text = "\n".join(
                f"Human: {human}\nAssistant: {assistant}"
                for human, assistant in chat_history
            )
            query = question
            if chat_history:
                query = await self._chain.question_generator.apredict(
                    question=question, chat_history=history_text
                )
            documents = await self._chain.retriever.ainvoke(query)
            answer_chain = self._chain.combine_docs_chain.llm_chain
            prompt = answer_chain.prompt.format_prompt(
                context="\n\n".join(document.page_content for document in documents),
                question=query,
                chat_history=history_text,
            )
            async with aclosing(
                answer_chain.llm.astream(prompt.to_messages())
            ) as chunks:
                async for chunk in chunks:
                    if isinstance(chunk.content, str) and chunk.content:
                        yield chunk.content
            yield self._extract_sources({"source_documents": documents})
        except APIError as error:
            raise self._generation_error(error) from error

    def _generation_error(self, error: APIError) -> ChatGenerationError:
        logger.warning(
            "Groq chat failed for model %s: %s (status %s). "
            "For model/access errors, check GROQ_MODEL and Groq permissions.",
            self._model_name,
            type(error).__name__,
            getattr(error, "status_code", None),
        )
        return ChatGenerationError(
            "Mira is temporarily unavailable. Please try again shortly."
        )

    @staticmethod
    def _extract_sources(result: dict[str, Any]) -> list[SourceReference]:
        sources: list[SourceReference] = []
        seen: set[tuple[str, int | None]] = set()
        for document in result.get("source_documents", []):
            source = document.metadata.get("source")
            if not source:
                continue
            page = document.metadata.get("page")
            if not isinstance(page, int):
                page = None
            reference = SourceReference(source=str(source), page=page)
            key = (reference.source, reference.page)
            if key not in seen:
                sources.append(reference)
                seen.add(key)
        return sources
