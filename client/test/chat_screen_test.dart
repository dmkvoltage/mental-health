import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare_client/features/chat/domain/chat_message.dart';
import 'package:mindcare_client/features/chat/domain/chat_repository.dart';
import 'package:mindcare_client/features/chat/presentation/chat_controller.dart';
import 'package:mindcare_client/features/chat/presentation/chat_screen.dart';
import 'package:provider/provider.dart';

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
