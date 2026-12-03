import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mindcare_client/core/network/api_exception.dart';
import 'package:mindcare_client/features/chat/data/chat_api_data_source.dart';
import 'package:mindcare_client/features/chat/domain/chat_message.dart';
import 'package:mindcare_client/features/chat/domain/chat_repository.dart';
import 'package:mindcare_client/features/chat/domain/chat_stream.dart';
import 'package:mindcare_client/features/chat/presentation/chat_controller.dart';

class StreamRepository implements StreamingChatRepository {
  final streams = <StreamController<ChatStreamEvent>>[];
  ChatCancellation? cancellation;
  String? lastSession;
  String? lastMessage;
  String? lastQuoteId;
  String? lastRequestId;
  @override
  Stream<ChatStreamEvent> streamMessage(
    String message, {
    String? sessionId,
    String? replyToMessageId,
    String? requestId,
    required ChatCancellation cancellation,
  }) {
    this.cancellation = cancellation;
    lastSession = sessionId;
    lastMessage = message;
    lastQuoteId = replyToMessageId;
    lastRequestId = requestId;
    final stream = StreamController<ChatStreamEvent>();
    streams.add(stream);
    return stream.stream;
  }

  @override
  Stream<ChatStreamEvent> streamAudio(
    Uint8List audio, {
    required String fileName,
    String? sessionId,
    String? replyToMessageId,
    String? requestId,
    required ChatCancellation cancellation,
  }) =>
      streamMessage('voice', sessionId: sessionId, cancellation: cancellation);
  @override
  Future<ChatReply> sendMessage(String message, {String? sessionId}) =>
      throw UnimplementedError();
  @override
  Future<ChatReply> sendAudio(
    Uint8List audio, {
    required String fileName,
    String? sessionId,
  }) => throw UnimplementedError();
}

const reply = ChatReply(
  sessionId: 'session',
  response: 'Hello there',
  sources: [SourceReference(name: 'guide.pdf', page: 1)],
  safetyNotice: false,
);
Future<void> tick() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'response grows before completion and attaches sources without another bubble',
    () async {
      final repository = StreamRepository();
      final controller = ChatController(repository);
      final pending = controller.sendMessage('hello');
      final stream = repository.streams.single;
      stream.add(const ChatStreamStart('session'));
      stream.add(const ChatStreamDelta('Hello'));
      await tick();
      expect(controller.messages.last.text, 'Hello');
      expect(controller.messages.last.isStreaming, isTrue);
      expect(controller.isSending, isTrue);
      stream.add(const ChatStreamDelta(' there'));
      stream.add(const ChatStreamComplete(reply));
      await stream.close();
      await pending;
      expect(controller.messages.length, 3);
      expect(controller.messages.last.text, 'Hello there');
      expect(controller.messages.last.sources.single.name, 'guide.pdf');
      expect(controller.messages.last.isStreaming, isFalse);
      controller.dispose();
    },
  );
  test(
    'retry replaces incomplete response and reuses the session without duplicating user',
    () async {
      final repository = StreamRepository();
      final controller = ChatController(repository);
      final first = controller.sendMessage('hello');
      repository.streams.last.add(const ChatStreamStart('session'));
      repository.streams.last.add(const ChatStreamDelta('partial'));
      repository.streams.last.addError(const ApiException('Disconnected'));
      await first;
      expect(controller.messages.last.interrupted, isTrue);
      final retry = controller.retryLastMessage();
      expect(repository.lastSession, 'session');
      repository.streams.last.add(const ChatStreamComplete(reply));
      await repository.streams.last.close();
      await retry;
      expect(controller.messages.where((m) => m.isUser).length, 1);
      expect(controller.messages.length, 3);
      expect(controller.error, isNull);
      controller.dispose();
    },
  );
  test(
    'transcribed voice can retry as text without uploading or duplicating its turn',
    () async {
      final repository = StreamRepository();
      final controller = ChatController(repository);
      final pending = controller.sendAudio(
        Uint8List.fromList([1, 2]),
        fileName: 'voice.wav',
      );
      repository.streams.single.add(
        const ChatStreamStart('session', transcript: 'I feel stressed'),
      );
      repository.streams.single.add(const ChatStreamDelta('Partial'));
      repository.streams.single.addError(const ApiException('Disconnected'));
      expect(
        await pending,
        isTrue,
        reason:
            'The transcript was accepted; the temporary audio can be discarded',
      );
      final retry = controller.retryLastMessage();
      expect(repository.lastMessage, 'I feel stressed');
      repository.streams.last.add(const ChatStreamComplete(reply));
      await repository.streams.last.close();
      await retry;
      expect(controller.messages.where((message) => message.isUser).length, 1);
      expect(controller.messages.length, 3);
      controller.dispose();
    },
  );
  test('stop cancels transport and ignores late tokens', () async {
    final repository = StreamRepository();
    final controller = ChatController(repository);
    final pending = controller.sendMessage('hello');
    repository.streams.single.add(const ChatStreamDelta('partial'));
    await tick();
    controller.stopResponse();
    expect(repository.cancellation!.isCancelled, isTrue);
    expect(controller.isSending, isFalse);
    repository.streams.single.add(const ChatStreamDelta('late'));
    await pending;
    expect(controller.messages.last.text, 'partial');
    expect(controller.messages.last.interrupted, isTrue);
    controller.dispose();
  });
  test(
    'SSE parser handles split UTF8 frames and rejects truncated streams',
    () async {
      final frames = [
        {'type': 'start', 'session_id': 'session', 'safety_notice': false},
        {'type': 'delta', 'delta': 'Let’s breathe 🌱'},
        {
          'type': 'done',
          'session_id': 'session',
          'response': 'Let’s breathe 🌱',
          'sources': [],
          'safety_notice': false,
        },
      ].map((e) => 'data: ${jsonEncode(e)}\n\n').join();
      final client = MockClient.streaming((request, body) async {
        expect(request.url.path, '/api/chat/stream');
        await body.drain<void>();
        return http.StreamedResponse(
          Stream.fromIterable(utf8.encode(frames).map((byte) => [byte])),
          200,
          headers: {'content-type': 'text/event-stream'},
        );
      });
      final source = ChatApiDataSource(
        client: client,
        baseUri: Uri.parse('http://localhost'),
      );
      final events = await source
          .streamMessage('hello', cancellation: ChatCancellation())
          .toList();
      expect((events[1] as ChatStreamDelta).text, 'Let’s breathe 🌱');
      expect(
        (events.last as ChatStreamComplete).reply.response,
        'Let’s breathe 🌱',
      );
      final broken = MockClient(
        (_) async => http.Response(
          'data: ${jsonEncode({'type': 'start', 'session_id': 'session', 'safety_notice': false})}\n\n',
          200,
          headers: {'content-type': 'text/event-stream'},
        ),
      );
      await expectLater(
        ChatApiDataSource(
          client: broken,
          baseUri: Uri.parse('http://localhost'),
        ).streamMessage('hello', cancellation: ChatCancellation()),
        emitsInOrder([
          isA<ChatStreamStart>(),
          emitsError(isA<ApiException>()),
          emitsDone,
        ]),
      );
      client.close();
      broken.close();
    },
  );
}
