import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mindcare_client/core/network/api_exception.dart';
import 'package:mindcare_client/features/chat/data/chat_api_data_source.dart';
import 'package:mindcare_client/features/chat/data/conversation_identity.dart';
import 'package:mindcare_client/features/chat/domain/chat_message.dart';
import 'package:mindcare_client/features/chat/domain/chat_repository.dart';
import 'package:mindcare_client/features/chat/domain/chat_stream.dart';
import 'package:mindcare_client/features/chat/presentation/chat_controller.dart';
import 'package:mindcare_client/features/chat/presentation/chat_screen.dart';
import 'package:mindcare_client/features/chat/presentation/widgets/chat_message_bubble.dart';

class _FailedVoiceRepository implements ChatRepository {
  int calls = 0;
  @override
  Future<ChatReply> sendAudio(
    Uint8List audio, {
    required String fileName,
    String? sessionId,
  }) async {
    calls++;
    throw const ApiException('Voice upload failed.');
  }

  @override
  Future<ChatReply> sendMessage(String message, {String? sessionId}) =>
      throw UnimplementedError();
}

class _Recorder extends RecordPlatform {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  @override
  void setOnConfigChanged(
    String recorderId,
    void Function(RecordConfig config)? handler,
  ) {}
  String? path;
  @override
  Future<void> create(String recorderId) async {}
  @override
  Future<bool> hasPermission(String recorderId, {bool request = true}) async =>
      true;
  @override
  Future<void> start(
    String recorderId,
    RecordConfig config, {
    required String path,
  }) async {
    this.path = path;
    File(path).writeAsBytesSync([1, 2, 3]);
  }

  @override
  Future<String?> stop(String recorderId) async => path;
  @override
  Future<void> cancel(String recorderId) async {}
  @override
  Future<void> dispose(String recorderId) async {}
  @override
  Stream<RecordState> onStateChanged(String recorderId) => const Stream.empty();
  @override
  Stream<RecordStop> onStopped(String recorderId) => const Stream.empty();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'text and voice lazily share the same persistent conversation credential',
    () async {
      final keys = <String>[];
      final client = MockClient((request) async {
        keys.add(request.headers['X-Conversation-Key']!);
        if (request.url.path.endsWith('/audio')) {
          expect(request.body, contains('name="request_id"'));
          expect(request.body, contains('name="reply_to_message_id"'));
        }
        return http.Response(
          'data: ${jsonEncode({'type': 'start', 'session_id': 's', 'safety_notice': false, 'transcript': 'Hello'})}\n\ndata: ${jsonEncode({'type': 'done', 'session_id': 's', 'response': 'Hello', 'sources': [], 'safety_notice': false, 'transcript': 'Hello'})}\n\n',
          200,
          headers: {'content-type': 'text/event-stream'},
        );
      });
      final source = ChatApiDataSource(
        client: client,
        baseUri: Uri.parse('https://example.test'),
      );
      await source
          .streamMessage('hello', cancellation: ChatCancellation())
          .toList();
      await source
          .streamAudio(
            Uint8List.fromList([1, 2]),
            fileName: 'voice.wav',
            requestId: 'req',
            replyToMessageId: 'quote',
            cancellation: ChatCancellation(),
          )
          .toList();
      expect(keys.toSet().length, 1);

      expect(keys.first.length, greaterThanOrEqualTo(40));
      expect(
        await loadConversationKey(Uri.parse('https://example.test')),
        keys.first,
      );
      client.close();
    },
  );
  testWidgets(
    'formatted responses render emphasis and lists and retain long-press selection',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.android),
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(20),
              child: SizedBox(
                width: 360,
                child: ChatMessageBubble(
                  message: ChatMessage(
                    role: ChatRole.assistant,
                    text:
                        'That sounds like a lot.\n\n1. **Take a pause** and breathe.\n2. Choose one small task.\n\nWhat would help most?',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.byType(MarkdownBody), findsOneWidget);
      expect(
        find.textContaining('**Take a pause**', findRichText: true),
        findsNothing,
      );
      final paragraph = find.text(
        'That sounds like a lot.',
        findRichText: true,
      );
      expect(paragraph, findsOneWidget);
      await tester.longPressAt(
        tester.getTopLeft(paragraph) + const Offset(20, 8),
      );
      await tester.pumpAndSettle();
      expect(find.text('Copy'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'discarding a failed voice draft clears its error and never sends it again',
    (tester) async {
      final previous = RecordPlatform.instance;
      final recorder = _Recorder();
      RecordPlatform.instance = recorder;
      final directory = Directory.systemTemp.createTempSync(
        'mindcare-voice-test-',
      );
      addTearDown(() {
        RecordPlatform.instance = previous;
        directory.deleteSync(recursive: true);
      });
      const channel = MethodChannel('plugins.flutter.io/path_provider');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (_) async => directory.path,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      final repository = _FailedVoiceRepository();
      final controller = ChatController(repository);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: controller,
          child: const MaterialApp(home: ChatScreen()),
        ),
      );
      await tester.tap(find.byTooltip('Record a voice message'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Stop recording'), findsOneWidget);
      await tester.tap(find.byTooltip('Stop recording'));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.byTooltip('Send voice message'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
      expect(find.text('Voice upload failed.'), findsOneWidget);
      await tester.runAsync(() async {
        await tester.tap(find.byTooltip('Discard recording'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      // Filesystem completion can arrive after the tap's async test zone exits.
      for (
        var attempt = 0;
        attempt < 10 && controller.error != null;
        attempt++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('Voice upload failed.'), findsNothing);
      expect(controller.error, isNull);
      expect(repository.calls, 1);
      expect(File(recorder.path!).existsSync(), isFalse);
      expect(find.byTooltip('Record a voice message'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    },
  );
}
