import 'dart:typed_data';

import '../domain/chat_message.dart';
import '../domain/chat_stream.dart';
import '../domain/chat_repository.dart';
import 'chat_api_data_source.dart';

class ChatRepositoryImpl implements StreamingChatRepository {
  const ChatRepositoryImpl(this._dataSource);

  final ChatApiDataSource _dataSource;

  @override
  Stream<ChatStreamEvent> streamMessage(
    String message, {
    String? sessionId,
    required ChatCancellation cancellation,
  }) => _dataSource.streamMessage(
    message,
    sessionId: sessionId,
    cancellation: cancellation,
  );

  @override
  Stream<ChatStreamEvent> streamAudio(
    Uint8List audio, {
    required String fileName,
    String? sessionId,
    required ChatCancellation cancellation,
  }) => _dataSource.streamAudio(
    audio,
    fileName: fileName,
    sessionId: sessionId,
    cancellation: cancellation,
  );

  @override
  Future<ChatReply> sendMessage(String message, {String? sessionId}) {
    return _dataSource.sendMessage(message, sessionId: sessionId);
  }

  @override
  Future<ChatReply> sendAudio(
    Uint8List audio, {
    required String fileName,
    String? sessionId,
  }) {
    return _dataSource.sendAudio(
      audio,
      fileName: fileName,
      sessionId: sessionId,
    );
  }
}
