import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mindcare_client/core/network/api_exception.dart';
import 'package:mindcare_client/features/chat/data/chat_api_data_source.dart';
import 'package:mindcare_client/features/chat/data/chat_repository_impl.dart';
import 'package:mindcare_client/features/chat/domain/chat_message.dart';
import 'package:mindcare_client/features/chat/domain/chat_repository.dart';
import 'package:mindcare_client/features/chat/domain/chat_stream.dart';
import 'package:mindcare_client/features/chat/presentation/chat_controller.dart';
import 'chat_streaming_test.dart' show StreamRepository, tick;

const saved = ChatConversation(
  sessionId: 'session',
  messages: [
    ChatMessage(id: 'u1', text: 'I struggle with sleep', role: ChatRole.user),
    ChatMessage(
      id: 'a1',
      text: 'Which part feels hardest?',
      role: ChatRole.assistant,
    ),
  ],
);

class MemoryRepository extends StreamRepository
    implements ConversationRepository {
  ChatConversation? conversation = saved;
  String? remembered;
  bool failRestore = false;
  bool forgotten = false;
  bool failRemember = false;
  @override
  Future<ChatConversation?> restoreConversation() async {
    if (failRestore) throw const ApiException('Offline');
    return conversation;
  }

  @override
  Future<void> rememberSession(String? id) async {
    if (failRemember) throw const ApiException('Storage full');
    remembered = id;
  }

  @override
  Future<void> forgetConversation(String id) async {
    forgotten = true;
    conversation = null;
    remembered = null;
  }
}

void main() {
  test(
    'local storage failure does not interrupt an otherwise successful streamed response',
    () async {
      final repository = MemoryRepository()..failRemember = true;
      final controller = ChatController(repository);
      await tick();
      final pending = controller.sendMessage('hello');
      repository.streams.single.add(const ChatStreamStart('session'));
      repository.streams.single.add(const ChatStreamDelta('Hello'));
      repository.streams.single.add(
        const ChatStreamComplete(
          ChatReply(
            sessionId: 'session',
            response: 'Hello',
            sources: [],
            safetyNotice: false,
          ),
        ),
      );
      await repository.streams.single.close();
      await pending;
      expect(controller.messages.last.text, 'Hello');
      expect(controller.messages.last.interrupted, isFalse);
      expect(controller.error, isNull);
      expect(controller.memoryWarning, isNotNull);
      repository.failRemember = false;
      await controller.retrySavingMemory();
      expect(controller.memoryWarning, isNull);
      controller.dispose();
    },
  );

  test(
    'restoration retains message IDs and quotes survive retries with the same request ID',
    () async {
      final repository = MemoryRepository();
      final controller = ChatController(repository);
      expect(controller.isRestoring, isTrue);
      await tick();
      expect(controller.messages.last.id, 'a1');
      controller.replyTo(controller.messages.last);
      expect(controller.replyTarget!.messageId, 'a1');
      final pending = controller.sendMessage('Falling asleep');
      expect(repository.lastQuoteId, 'a1');
      final requestId = repository.lastRequestId;
      expect(requestId, matches(RegExp(r'^[a-f0-9-]{36}$')));
      expect(
        controller.messages.last.replyTo!.text,
        'Which part feels hardest?',
      );
      repository.streams.last.add(
        const ChatStreamStart(
          'session',
          userMessageId: 'u2',
          responseMessageId: 'a2',
        ),
      );
      repository.streams.last.add(const ChatStreamDelta('Partial'));
      repository.streams.last.addError(const ApiException('Disconnected'));
      await pending;
      final retry = controller.retryLastMessage();
      expect(repository.lastQuoteId, 'a1');
      expect(repository.lastRequestId, requestId);
      repository.streams.last.add(
        const ChatStreamComplete(
          ChatReply(
            sessionId: 'session',
            response: 'Tell me about bedtime.',
            sources: [],
            safetyNotice: false,
            userMessageId: 'u2',
            responseMessageId: 'a2',
          ),
        ),
      );
      await repository.streams.last.close();
      await retry;
      expect(controller.messages.last.id, 'a2');
      expect(
        controller.messages
            .where((message) => message.text == 'Falling asleep')
            .length,
        1,
      );
      expect(repository.remembered, 'session');
      controller.dispose();
    },
  );
  test(
    'failed restoration preserves saved conversation until retry, and forgetting removes it',
    () async {
      final repository = MemoryRepository()..failRestore = true;
      final controller = ChatController(repository);
      await tick();
      await controller.sendMessage('hello');
      expect(repository.streams, isEmpty);
      expect(controller.error, isNotNull);
      repository.failRestore = false;
      await controller.retryLastMessage();
      expect(controller.messages.last.id, 'a1');
      expect(await controller.forgetConversation(), isTrue);
      expect(repository.forgotten, isTrue);
      expect(controller.messages.length, 1);
      expect(controller.canForgetConversation, isFalse);
      controller.dispose();
    },
  );
  test(
    'repository restores UTF8 quotes and citations using the device key and removes local pointer on delete',
    () async {
      SharedPreferences.setMockInitialValues({
        'chat.session.http://localhost:8000': 'session',
      });
      final preferences = await SharedPreferences.getInstance();
      final client = MockClient((request) async {
        expect(request.headers['X-Conversation-Key'], 'device-secret');
        if (request.method == 'DELETE') return http.Response('', 204);
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'session_id': 'session',
              'messages': [
                {
                  'message_id': 'u1',
                  'role': 'user',
                  'content': 'I’m feeling anxious 🌱',
                },
                {
                  'message_id': 'a1',
                  'role': 'assistant',
                  'content': 'What feels difficult?',
                  'sources': [
                    {'source': 'guide.pdf', 'page': 2},
                  ],
                },
                {
                  'message_id': 'u2',
                  'role': 'user',
                  'content': 'This part',
                  'reply_to_message_id': 'a1',
                },
              ],
            }),
          ),
          200,
        );
      });
      final repository = ChatRepositoryImpl(
        ChatApiDataSource(
          client: client,
          baseUri: Uri.parse('http://localhost:8000'),
          headers: const {'X-Conversation-Key': 'device-secret'},
        ),
        preferences: preferences,
      );
      final conversation = await repository.restoreConversation();
      expect(conversation!.messages.first.text, 'I’m feeling anxious 🌱');
      expect(conversation.messages.last.replyTo!.text, 'What feels difficult?');
      expect(conversation.messages[1].sources.single.page, 2);
      await repository.forgetConversation('session');
      expect(await repository.restoreConversation(), isNull);
      client.close();
    },
  );
}
