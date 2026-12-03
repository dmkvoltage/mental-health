import asyncio
import json
from contextlib import aclosing
from types import SimpleNamespace
from uuid import uuid4

from langchain_core.documents import Document
from langchain_core.messages import AIMessageChunk
from langchain_core.prompts import PromptTemplate

from app.models.chat import ChatSession, SourceReference
from app.services.chat_service import ChatService
from app.services.knowledge_base import ChatGenerationError, KnowledgeBase
from test_api import api_client  # shared application fixture


def events(response):
    assert response.status_code == 200
    assert response.headers['content-type'].startswith('text/event-stream')
    return [json.loads(line[6:]) for line in response.text.splitlines() if line.startswith('data: ')]


def test_streaming_chat_commits_complete_turn_with_sources(api_client):
    client, base = api_client

    async def stream(question, history):
        answer, sources = base.answer(question, history)
        yield answer[:10]
        yield answer[10:]
        yield sources
    base.stream_answer = stream
    received = events(client.post('/api/chat/stream', json={'message': 'What is stress?'}))
    assert [item['type'] for item in received] == ['start', 'delta', 'delta', 'done']
    done = received[-1]
    assert ''.join(item['delta'] for item in received if item['type'] == 'delta') == done['response']
    assert done['sources'] == [{'source': 'guide.pdf', 'page': 2}]
    events(client.post('/api/chat/stream', json={'message': 'Explain more', 'session_id': done['session_id']}))
    assert base.calls[-1][1] == [('What is stress?', done['response'])]
    assert client.get(f"/api/sessions/{done['session_id']}").json()['message_count'] == 4


def test_partial_failure_does_not_commit_and_retry_is_clean(api_client):
    client, base = api_client

    async def failing(*args):
        yield 'Partial answer'
        raise ChatGenerationError('Provider unavailable')
    base.stream_answer = failing
    received = events(client.post('/api/chat/stream', json={'message': 'What is stress?'}))
    assert received[-1]['type'] == 'error'
    session_id = received[0]['session_id']
    assert client.get(f'/api/sessions/{session_id}').json()['message_count'] == 0

    async def successful(question, history):
        assert history == []
        yield 'Complete answer'
        yield []
    base.stream_answer = successful
    received = events(client.post('/api/chat/stream', json={'message': 'What is stress?', 'session_id': session_id}))
    assert received[-1]['type'] == 'done'
    assert client.get(f'/api/sessions/{session_id}').json()['message_count'] == 2


def test_crisis_stream_bypasses_provider(api_client):
    client, base = api_client
    received = events(client.post('/api/chat/stream', json={'message': 'I want to kill myself'}))
    assert received[0]['safety_notice'] is True
    assert received[-1]['safety_notice'] is True
    assert base.calls == []


def test_audio_stream_includes_transcript(api_client):
    client, base = api_client

    async def stream(question, history):
        yield 'I hear you.'
        yield [SourceReference(source='guide.pdf', page=2)]
    base.stream_answer = stream
    received = events(client.post('/api/chat/audio', data={'stream': 'true'}, files={'audio': ('voice.wav', b'voice', 'audio/wav')}))
    assert received[0]['transcript'] == 'I have been feeling overwhelmed.'
    assert received[-1]['transcript'] == received[0]['transcript']
    assert received[-1]['response'] == 'I hear you.'


def test_generation_is_incremental_and_cancellation_closes_provider():
    async def check():
        closed = False
        gate = asyncio.Event()

        class Retriever:
            async def ainvoke(self, query):
                assert query == 'stress'
                return [Document(page_content='context', metadata={'source': 'guide.pdf', 'page': 1})]

        class Model:
            async def astream(self, messages):
                nonlocal closed
                try:
                    yield AIMessageChunk(content='First token')
                    await gate.wait()
                    yield AIMessageChunk(content=' final token')
                finally:
                    closed = True

        chain = SimpleNamespace(retriever=Retriever(), combine_docs_chain=SimpleNamespace(llm_chain=SimpleNamespace(
            llm=Model(), prompt=PromptTemplate.from_template('{context} {question} {chat_history}')
        )))
        base = KnowledgeBase(chain)
        session = ChatSession(session_id=uuid4())
        async with aclosing(ChatService(base).stream_reply(session, 'stress')) as stream:
            assert (await anext(stream))['type'] == 'start'
            first = await asyncio.wait_for(anext(stream), timeout=1)
            assert first == {'type': 'delta', 'delta': 'First token'}
            assert session.history == []
            assert session.lock.locked()
        assert closed
        assert not session.lock.locked()
        assert session.history == []
    asyncio.run(check())
