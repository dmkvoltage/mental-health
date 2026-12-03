import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare_client/features/chat/domain/chat_message.dart';
import 'package:mindcare_client/features/chat/domain/chat_repository.dart';
import 'package:mindcare_client/features/chat/presentation/chat_controller.dart';

class _AudioChatRepository implements ChatRepository {
  @override
  Future<ChatReply> sendAudio(
    Uint8List audio, {
    required String fileName,
    String? sessionId,
  }) async {
    expect(audio, [1, 2, 3]);
    expect(fileName, 'recording.wav');
    return const ChatReply(
      sessionId: 'session-voice',
      response: 'Thank you for sharing that.',
      sources: [],
      safetyNotice: false,
      transcript: 'I feel anxious.',
    );
  }

  @override
  Future<ChatReply> sendMessage(String message, {String? sessionId}) async {
    throw UnimplementedError();
  }
}

void main() {
  test(
    'voice replies show the transcript and response in the conversation',
    () async {
      final controller = ChatController(_AudioChatRepository());

      final sent = await controller.sendAudio(
        Uint8List.fromList([1, 2, 3]),
        fileName: 'recording.wav',
      );

      expect(sent, isTrue);
      expect(controller.messages[1].text, 'I feel anxious.');
      expect(controller.messages[1].isUser, isTrue);
      expect(controller.messages[2].text, 'Thank you for sharing that.');
      expect(controller.messages[2].isUser, isFalse);
      expect(controller.isSending, isFalse);
    },
  );
}
