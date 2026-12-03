import 'dart:typed_data';

import 'chat_message.dart';

abstract interface class ChatRepository {
  Future<ChatReply> sendMessage(String message, {String? sessionId});

  Future<ChatReply> sendAudio(
    Uint8List audio, {
    required String fileName,
    String? sessionId,
  });
}
