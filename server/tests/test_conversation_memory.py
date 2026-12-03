import asyncio
import json
from types import SimpleNamespace
from uuid import UUID, uuid4

import pytest
from fastapi.testclient import TestClient
from groq import APIStatusError
from httpx import Request, Response
from langchain_core.documents import Document
from langchain_core.messages import AIMessageChunk, HumanMessage, SystemMessage

from app import main as app_module
from app.models.chat import ChatMessage, SourceReference
from app.services.conversation_memory import byte_size, select_history
from app.services.knowledge_base import KnowledgeBase
from app.services.session_service import SessionService, conversation_owner
from test_api import StubAudioTranscriptionService, StubKnowledgeBase, api_client


def test_large_history_recalls_early_facts_and_recent_corrections_in_order():
    history = [('My name is Alex. My partner is Sam.', 'Thank you for telling me.')]
    history.extend((f'Unrelated daily update {index}. ' + 'quiet day ' * 90, 'I hear you. ' * 40) for index in range(200))
    history.append(('Please call me River now, not Alex.', 'Of course, River.'))
    selected = select_history(history, 'What is my name and who is my partner?', 8192)
    assert selected[0] == history[0]
    assert selected[-1] == history[-1]
    assert sum(byte_size(user) + byte_size(answer) + 32 for user, answer in selected) <= 8192
    assert len(history) == 202  # Selection never destroys the durable transcript.


def test_context_budget_and_roles_preserve_latest_user_request():
    base = KnowledgeBase(object(), context_max_bytes=8192)
    history = [('My name is Alex.', 'Hi Alex.')] + [('a' * 5000, 'b' * 5000)] * 40
    docs = [Document(page_content='reference ' * 10000)]
    question = 'Quoted content ' * 1000 + '\nCurrent user message:\nCan we focus on my sleep?'
    messages = base._answer_messages(question, history, docs, 8192)
    assert isinstance(messages[0], SystemMessage)
    assert isinstance(messages[-1], HumanMessage)
    assert messages[-1].content.endswith('Can we focus on my sleep?')
    assert sum(byte_size(item.content) + 16 for item in messages) < 8192


def test_sqlite_restore_preserves_ids_quotes_sources_and_deletion(tmp_path):
    path = tmp_path / 'conversations.sqlite3'
    first = SessionService(path)
    session = first.create()
    original = ChatMessage(role='assistant', content='Which part of sleep feels hardest?', sources=[SourceReference('sleep.pdf', 3)])
    user = ChatMessage(role='user', content='Falling asleep', reply_to_message_id=original.message_id)
    # Real histories always contain complete user/assistant pairs.
    session.messages = [ChatMessage(role='user', content='I struggle with sleep'), original, user,
                        ChatMessage(role='assistant', content='Tell me about bedtime.')]
    first.save(session)
    restored_service = SessionService(path)
    restored = restored_service.get(session.session_id)
    assert restored.messages[1].message_id == original.message_id
    assert restored.messages[1].sources == [SourceReference('sleep.pdf', 3)]
    assert restored.messages[2].reply_to_message_id == original.message_id
    assert 'Which part of sleep feels hardest?' in restored.history[1][0]
    assert restored.history[1][0].endswith('Falling asleep')
    assert path.stat().st_mode & 0o777 == 0o600
    assert restored_service.delete(session.session_id)
    assert SessionService(path).get(session.session_id) is None


def test_owner_scope_blocks_read_list_save_and_delete_of_other_devices(tmp_path):
    store = SessionService(tmp_path / 'private.sqlite3')
    token = conversation_owner.set('device-a')
    try:
        session = store.create()
    finally:
        conversation_owner.reset(token)
    token = conversation_owner.set('device-b')
    try:
        assert store.get(session.session_id) is None
        assert store.list() == []
        assert not store.delete(session.session_id)
        with pytest.raises(PermissionError):
            store.save(session)
    finally:
        conversation_owner.reset(token)


def test_quoted_reply_is_validated_and_included_in_model_context(api_client):
    client, base = api_client
    first = client.post('/api/chat', json={'message': 'I want to discuss sleep.'}).json()
    assert first['response_message_id']
    follow_up = client.post('/api/chat', json={
        'session_id': first['session_id'], 'message': 'Can you explain this?',
        'reply_to_message_id': first['response_message_id'],
    })
    assert follow_up.status_code == 200
    assert 'Here is a context-based response.' in base.calls[-1][0]
    assert base.calls[-1][0].endswith('Can you explain this?')
    detail = client.get(f"/api/sessions/{first['session_id']}").json()
    assert detail['messages'][2]['content'] == 'Can you explain this?'
    assert detail['messages'][2]['reply_to_message_id'] == first['response_message_id']
    second = client.post('/api/sessions').json()
    for endpoint in ('/api/chat', '/api/chat/stream'):
        wrong = client.post(endpoint, json={'session_id': second['session_id'], 'message': 'Explain',
                                           'reply_to_message_id': first['response_message_id']})
        assert wrong.status_code == 422
    assert len(base.calls) == 2


def test_persistent_api_requires_device_key_and_restores_after_restart(tmp_path, monkeypatch):
    monkeypatch.setenv('GROQ_API_KEY', 'test-key')
    monkeypatch.setenv('CHAT_DATABASE_PATH', str(tmp_path / 'sessions.sqlite3'))
    monkeypatch.setattr(app_module, 'build_knowledge_base', lambda _: StubKnowledgeBase())
    monkeypatch.setattr(app_module, 'build_audio_transcription_service', lambda _: StubAudioTranscriptionService())
    owner_a = {'X-Conversation-Key': 'a' * 43}
    owner_b = {'X-Conversation-Key': 'b' * 43}
    with TestClient(app_module.create_app()) as client:
        assert client.post('/api/sessions').status_code == 401
        response = client.post('/api/chat', headers=owner_a, json={'message': 'My name is River.'})
        assert response.status_code == 200
        session_id = response.json()['session_id']
        assert client.get('/api/sessions', headers=owner_b).json() == []
        assert client.get(f'/api/sessions/{session_id}', headers=owner_b).status_code == 404
        assert client.delete(f'/api/sessions/{session_id}', headers=owner_b).status_code == 404
        # Preflight cannot include the secret header value.
        preflight = client.options('/api/chat/stream', headers={'origin': 'http://localhost:3000', 'access-control-request-method':'POST', 'access-control-request-headers':'x-conversation-key,content-type'})
        assert preflight.status_code == 200
    with TestClient(app_module.create_app()) as client:
        restored = client.get(f'/api/sessions/{session_id}', headers=owner_a).json()
        assert restored['messages'][0]['content'] == 'My name is River.'
        follow_up = client.post('/api/chat', headers=owner_a, json={'session_id':session_id, 'message':'What did I tell you?'})
        assert follow_up.status_code == 200
        assert len(client.app.state.chat_service._knowledge_base.calls[-1][1]) == 1
        assert client.delete(f'/api/sessions/{session_id}', headers=owner_a).status_code == 204
    with TestClient(app_module.create_app()) as client:
        assert client.get(f'/api/sessions/{session_id}', headers=owner_a).status_code == 404


def test_context_limit_retry_shrinks_before_any_tokens_and_does_not_leak_rewrite():
    async def check():
        seen = []
        class Generator:
            async def apredict(self, **kwargs):
                return 'Rewritten search query only'
        class Retriever:
            async def ainvoke(self, query):
                assert query == 'Rewritten search query only'
                return [Document(page_content='sleep context')]
        class Model:
            async def astream(self, messages):
                seen.append(sum(byte_size(item.content) for item in messages))
                if len(seen) == 1:
                    request = Request('POST', 'https://api.groq.com/openai/v1/chat/completions')
                    raise APIStatusError('Request too large', response=Response(413, request=request), body={})
                assert messages[-1].content == 'What about my sleep?'
                yield AIMessageChunk(content='Let’s discuss your sleep.')
        chain = SimpleNamespace(question_generator=Generator(), retriever=Retriever(), combine_docs_chain=SimpleNamespace(llm_chain=SimpleNamespace(llm=Model())))
        base = KnowledgeBase(chain)
        history = [('I had a long day ' * 100, 'I hear you ' * 100)] * 100
        result = [item async for item in base.stream_answer('What about my sleep?', history)]
        assert result == ['Let’s discuss your sleep.', []]
        assert seen[1] < seen[0]
    asyncio.run(check())


def test_repeated_request_returns_same_response_without_duplicate_turns(api_client):
    client, base = api_client
    request_id = str(uuid4())
    first = client.post('/api/chat', json={'message':'What is stress?', 'request_id':request_id}).json()
    assert first['user_message_id'] == request_id
    retry = client.post('/api/chat/stream', json={'session_id':first['session_id'], 'message':'What is stress?', 'request_id':request_id})
    events = [json.loads(line[6:]) for line in retry.text.splitlines() if line.startswith('data: ')]
    assert events[-1]['response_message_id'] == first['response_message_id']
    assert events[-1]['response'] == first['response']
    assert len(base.calls) == 1
    assert client.get(f"/api/sessions/{first['session_id']}").json()['message_count'] == 2
    conflict = client.post('/api/chat', json={'session_id':first['session_id'], 'message':'A different message', 'request_id':request_id})
    assert conflict.status_code == 422


def test_persistent_stream_commits_under_its_device_scope(tmp_path, monkeypatch):
    class StreamingBase(StubKnowledgeBase):
        async def stream_answer(self, question, history):
            answer, sources = self.answer(question, history)
            yield answer
            yield sources
    monkeypatch.setenv('GROQ_API_KEY', 'test-key')
    monkeypatch.setenv('CHAT_DATABASE_PATH', str(tmp_path / 'stream.sqlite3'))
    monkeypatch.setattr(app_module, 'build_knowledge_base', lambda _: StreamingBase())
    monkeypatch.setattr(app_module, 'build_audio_transcription_service', lambda _: StubAudioTranscriptionService())
    headers = {'X-Conversation-Key': 'c' * 43}
    request_id = str(uuid4())
    with TestClient(app_module.create_app()) as client:
        response = client.post('/api/chat/stream', headers=headers, json={'message':'I feel stressed', 'request_id':request_id})
        events = [json.loads(line[6:]) for line in response.text.splitlines() if line.startswith('data: ')]
        assert events[-1]['type'] == 'done'
        session_id = events[-1]['session_id']
        response_id = events[-1]['response_message_id']
    with TestClient(app_module.create_app()) as client:
        result = client.post('/api/chat', headers=headers, json={'session_id':session_id, 'message':'I feel stressed','request_id':request_id})
        assert result.json()['response_message_id'] == response_id
        assert client.app.state.chat_service._knowledge_base.calls == []
        assert client.get(f'/api/sessions/{session_id}', headers=headers).json()['message_count'] == 2


def test_failed_storage_rolls_back_turn_in_memory_and_on_disk(tmp_path, monkeypatch):
    from app.services.chat_service import ChatService
    path = tmp_path / 'rollback.sqlite3'
    store = SessionService(path)
    session = store.create()
    def fail_save(*args):
        raise OSError('Disk full')
    monkeypatch.setattr(store, 'save', fail_save)
    with pytest.raises(OSError):
        asyncio.run(ChatService(StubKnowledgeBase(), store).reply(session, 'I feel stressed'))
    assert session.messages == []
    assert session.history == []
    assert SessionService(path).get(session.session_id).messages == []
