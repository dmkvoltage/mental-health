import 'dart:typed_data';

import 'chat_message.dart';
import 'chat_stream.dart';

abstract interface class ChatRepository {
  Future<ChatReply> sendMessage(String message, {String? sessionId});

  Future<ChatReply> sendAudio(
    Uint8List audio, {
    required String fileName,
    String? sessionId,
  });
}

abstract interface class StreamingChatRepository implements ChatRepository {
  Stream<ChatStreamEvent> streamMessage(
    String message, {
    String? sessionId,
    required ChatCancellation cancellation,
  });
  Stream<ChatStreamEvent> streamAudio(
    Uint8List audio, {
    required String fileName,
    String? sessionId,
    required ChatCancellation cancellation,
  });
}
