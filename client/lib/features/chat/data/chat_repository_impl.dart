import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/chat_message.dart';
import '../../../core/network/api_exception.dart';
import '../domain/chat_stream.dart';
import '../domain/chat_repository.dart';
import 'chat_api_data_source.dart';

class ChatRepositoryImpl implements ConversationRepository {
  const ChatRepositoryImpl(this._dataSource, {this.preferences});

  final SharedPreferences? preferences;
  String get _sessionKey => 'chat.session.${_dataSource.baseUri}';

  @override
  Future<ChatConversation?> restoreConversation() async {
    final id = preferences?.getString(_sessionKey);
    return id == null ? null : _dataSource.readConversation(id);
  }

  @override
  Future<void> rememberSession(String? sessionId) async {
    final stored = sessionId == null
        ? await preferences?.remove(_sessionKey)
        : await preferences?.setString(_sessionKey, sessionId);
    if (stored == false) {
      throw const ApiException(
        'Conversation could not be saved on this device.',
      );
    }
  }

  @override
  Future<void> forgetConversation(String sessionId) async {
    await _dataSource.deleteConversation(sessionId);
    await rememberSession(null);
  }

  final ChatApiDataSource _dataSource;

  @override
  Stream<ChatStreamEvent> streamMessage(
    String message, {
    String? sessionId,
    String? replyToMessageId,
    String? requestId,
    required ChatCancellation cancellation,
  }) => _dataSource.streamMessage(
    message,
    sessionId: sessionId,
    replyToMessageId: replyToMessageId,
    requestId: requestId,
    cancellation: cancellation,
  );

  @override
  Stream<ChatStreamEvent> streamAudio(
    Uint8List audio, {
    required String fileName,
    String? sessionId,
    String? replyToMessageId,
    String? requestId,
    required ChatCancellation cancellation,
  }) => _dataSource.streamAudio(
    audio,
    fileName: fileName,
    sessionId: sessionId,
    replyToMessageId: replyToMessageId,
    requestId: requestId,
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
