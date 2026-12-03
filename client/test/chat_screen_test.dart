import 'dart:typed_data';

import 'package:flutter/material.dart';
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
      response: 'A gentle response.',
      sources: const [],
      safetyNotice: false,
    );
  }
}

void main() {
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
