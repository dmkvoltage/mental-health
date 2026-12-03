import 'dart:async';
import 'package:mindcare_client/features/chat/domain/chat_stream.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mindcare_client/features/chat/presentation/widgets/chat_message_bubble.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare_client/app/mindcare_app.dart';
import 'package:mindcare_client/core/state/wellbeing_store.dart';
import 'package:mindcare_client/features/chat/domain/chat_message.dart';
import 'package:mindcare_client/features/chat/domain/chat_repository.dart';
import 'package:mindcare_client/features/chat/presentation/chat_controller.dart';
import 'package:mindcare_client/features/chat/presentation/chat_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ChatRepository implements ChatRepository {
  _ChatRepository({this.response = 'A gentle response.'});
  final String response;
  @override
  Future<ChatReply> sendAudio(
    Uint8List audio, {
    required String fileName,
    String? sessionId,
  }) async {
    return const ChatReply(
      sessionId: 'session-1',
      response: 'I am listening.',
      sources: [],
      safetyNotice: false,
      transcript: 'Spoken message',
    );
  }

  @override
  Future<ChatReply> sendMessage(String message, {String? sessionId}) async {
    return ChatReply(
      sessionId: 'session-1',
      response: response,
      userMessageId: 'user-1',
      responseMessageId: 'mira-1',
      sources: const [],
      safetyNotice: false,
    );
  }
}

class _StreamingRepository extends _ChatRepository
    implements StreamingChatRepository {
  final events = StreamController<ChatStreamEvent>();
  @override
  Stream<ChatStreamEvent> streamMessage(
    String message, {
    String? sessionId,
    String? replyToMessageId,
    String? requestId,
    required ChatCancellation cancellation,
  }) => events.stream;
  @override
  Stream<ChatStreamEvent> streamAudio(
    Uint8List audio, {
    required String fileName,
    String? sessionId,
    String? replyToMessageId,
    String? requestId,
    required ChatCancellation cancellation,
  }) => events.stream;
}

void main() {
  testWidgets(
    'quoted replies show a cancellable preview and keep the quote on the sent message',
    (tester) async {
      final controller = ChatController(_ChatRepository());
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: controller,
          child: const MaterialApp(home: ChatScreen()),
        ),
      );
      await tester.tap(find.text('I feel stressed'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Reply to Mira'));
      await tester.pumpAndSettle();
      expect(find.text('Replying to Mira'), findsOneWidget);
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.tap(find.byTooltip('Cancel reply'));
      await tester.pumpAndSettle();
      expect(find.text('Replying to Mira'), findsNothing);
      await tester.tap(find.byTooltip('Reply to Mira'));
      await tester.enterText(find.byType(TextField), 'Can you explain this?');
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
      final sent = controller.messages.firstWhere(
        (message) => message.text == 'Can you explain this?',
      );
      expect(sent.replyTo!.messageId, 'mira-1');
      expect(sent.replyTo!.text, 'A gentle response.');
      expect(controller.replyTarget, isNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    },
  );

  testWidgets(
    'reading older text and drafting stays stable while new tokens arrive',
    (tester) async {
      tester.view.physicalSize = const Size(384, 824);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final repository = _StreamingRepository();
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => ChatController(repository),
          child: const MaterialApp(home: ChatScreen()),
        ),
      );
      await tester.tap(find.byType(TextField));
      tester.view.viewInsets = const FakeViewPadding(bottom: 330);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'hello');
      await tester.tap(find.byTooltip('Send message'));
      repository.events.add(const ChatStreamStart('session'));
      repository.events.add(
        ChatStreamDelta(
          List.filled(40, 'Take a moment to breathe.').join('\n'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
      expect(find.byTooltip('Stop generating'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'My next thought');
      final listHeight = tester.getSize(find.byType(ListView)).height;
      await tester.drag(find.byType(ListView), const Offset(0, 200));
      await tester.pumpAndSettle();
      final scrollable = tester.state<ScrollableState>(
        find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      final position = scrollable.position.pixels;
      repository.events.add(const ChatStreamDelta(' Another gentle thought.'));
      await tester.pumpAndSettle();
      expect(scrollable.position.pixels, closeTo(position, 1));
      expect(find.text('My next thought'), findsOneWidget);
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.tap(find.text('Jump to latest'));
      await tester.pumpAndSettle();
      expect(scrollable.position.extentAfter, lessThan(1));
      await tester.tap(find.byTooltip('Stop generating'));
      await tester.pumpAndSettle();
      await repository.events.close();
      expect(find.byTooltip('Send message'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'composer is compact and scrolling a long reply keeps the keyboard open',
    (tester) async {
      tester.view.physicalSize = const Size(384, 824);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => ChatController(
            _ChatRepository(
              response: List.filled(
                35,
                'A gentle response to reflect on.',
              ).join('\n'),
            ),
          ),
          child: MaterialApp(
            theme: ThemeData(platform: TargetPlatform.android),
            home: const ChatScreen(),
          ),
        ),
      );
      await tester.tap(find.byType(TextField));
      tester.view.viewInsets = const FakeViewPadding(bottom: 330);
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(TextField)).height,
        lessThanOrEqualTo(56),
      );
      await tester.enterText(find.byType(TextField), 'hello');
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
      final listHeight = tester.getSize(find.byType(ListView)).height;
      await tester.drag(find.byType(ListView), const Offset(0, 200));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
      expect(find.text('Jump to latest'), findsOneWidget);
      expect(tester.getSize(find.byType(ListView)).height, listHeight);
      expect(
        find.ancestor(
          of: find.text('Jump to latest'),
          matching: find.byType(Positioned),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'assistant text starts on the left and long press exposes copy options',
    (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.android),
          home: const Scaffold(
            body: SizedBox(
              width: 380,
              child: ChatMessageBubble(
                message: ChatMessage(
                  text: 'A gentle response for you.',
                  role: ChatRole.assistant,
                ),
              ),
            ),
          ),
        ),
      );
      final response = find.text('A gentle response for you.');
      expect(tester.getTopLeft(response).dx, lessThan(90));
      expect(tester.widget<Text>(response).textAlign, TextAlign.left);
      await tester.longPressAt(
        tester.getTopLeft(response) + const Offset(45, 10),
      );
      await tester.pumpAndSettle();
      expect(find.text('Copy'), findsOneWidget);
      expect(find.text('Select all'), findsOneWidget);
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Copy response'));
      await tester.pumpAndSettle();
      expect(copied, 'A gentle response for you.');
      expect(tester.takeException(), isNull);
    },
  );

  for (final scenario in [
    (const Size(384, 824), 330.0, 1.0),
    (const Size(360, 640), 300.0, 1.5),
  ]) {
    testWidgets('chat input stays usable above the keyboard at ${scenario.$1}', (
      tester,
    ) async {
      tester.view.physicalSize = scenario.$1;
      tester.view.devicePixelRatio = 1;
      tester.view.viewPadding = const FakeViewPadding(top: 34, bottom: 16);
      tester.view.padding = const FakeViewPadding(top: 34, bottom: 16);
      tester.platformDispatcher.textScaleFactorTestValue = scenario.$3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.view.resetViewPadding);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      SharedPreferences.setMockInitialValues({
        'onboarded': true,
        'name': 'Kingo',
      });
      final store = WellbeingStore(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        MindCareApp(
          chatRepository: _ChatRepository(),
          wellbeingStore: store,
          showStartup: false,
        ),
      );
      await tester.tap(find.byTooltip('Conversations'));
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'Before opening the keyboard',
      );
      await tester.tap(find.byType(TextField));
      tester.view.viewInsets = FakeViewPadding(bottom: scenario.$2);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.testTextInput.isVisible, isTrue);
      expect(
        tester.getTopLeft(find.text('A space to talk')).dy,
        greaterThanOrEqualTo(34),
      );
      await tester.enterText(
        find.byType(TextField),
        'I feel stressed.\nI would like to talk.\nIt has been a long day.\nCan you help me reflect?',
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final send = find.byTooltip('Send message');
      expect(
        tester.getBottomRight(send).dy,
        lessThanOrEqualTo(scenario.$1.height - scenario.$2),
      );
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(find.text('A gentle response.'), findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding();
      await tester.pumpAndSettle();
      expect(find.text('Today'), findsOneWidget);
      expect(find.byTooltip('Settings'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('chat introduces the support space and voice option', (
    tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ChatController(_ChatRepository()),
        child: const MaterialApp(home: ChatScreen()),
      ),
    );

    expect(find.text('A space to talk'), findsOneWidget);
    expect(find.byTooltip('Record a voice message'), findsOneWidget);
    expect(
      find.textContaining('not a substitute for professional care'),
      findsOneWidget,
    );
    expect(find.text('I feel stressed'), findsOneWidget);
  });

  testWidgets('a suggested prompt becomes a conversation message', (
    tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ChatController(_ChatRepository()),
        child: const MaterialApp(home: ChatScreen()),
      ),
    );

    await tester.tap(find.text('I feel stressed'));
    await tester.pumpAndSettle();

    expect(find.text('A gentle response.'), findsOneWidget);
    expect(find.text('I feel stressed'), findsOneWidget);
  });
}
