import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../domain/chat_message.dart';
import '../domain/chat_repository.dart';
import '../domain/chat_stream.dart';

class ChatController extends ChangeNotifier {
  ChatController(this._repository);
  final ChatRepository _repository;
  static const _greeting = ChatMessage(
    text: "Hi, I’m Mira. I’m here to listen. What’s on your mind today?",
    role: ChatRole.assistant,
  );
  final List<ChatMessage> _messages = [_greeting];
  String? _sessionId;
  String? _pendingMessage;
  String? _error;
  bool _isSending = false;
  bool _disposed = false;
  int _operation = 0;
  int? _responseIndex;
  ChatCancellation? _cancellation;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isSending => _isSending;
  bool get isWaitingForResponse => _isSending && _responseIndex == null;
  String? get error => _error;

  Future<void> sendMessage(String input) async {
    final message = input.trim();
    if (message.isEmpty || _isSending) return;
    _responseIndex = null;
    _pendingMessage = message;
    _messages.add(ChatMessage(text: message, role: ChatRole.user));
    await _submit(message);
  }

  Future<void> retryLastMessage() async {
    if (_pendingMessage == null || _isSending) return;
    if (_responseIndex != null) _messages.removeAt(_responseIndex!);
    _responseIndex = null;
    await _submit(_pendingMessage!);
  }

  Future<bool> sendAudio(Uint8List audio, {required String fileName}) async {
    if (audio.isEmpty || _isSending) return false;
    _pendingMessage = null;
    _responseIndex = null;
    return _submit(null, audio: audio, fileName: fileName);
  }

  Future<bool> _submit(
    String? message, {
    Uint8List? audio,
    String? fileName,
  }) async {
    final operation = ++_operation;
    final cancellation = ChatCancellation();
    _cancellation = cancellation;
    _isSending = true;
    _error = null;
    notifyListeners();
    bool transcriptAdded = false;
    void addTranscript(String? transcript) {
      if (audio == null || transcriptAdded) return;
      if (transcript == null || transcript.trim().isEmpty) {
        throw const ApiException('No speech was detected. Please try again.');
      }
      _messages.add(ChatMessage(text: transcript, role: ChatRole.user));
      // After transcription, retries use text so the voice turn is never duplicated.
      _pendingMessage = transcript;
      transcriptAdded = true;
    }

    void complete(ChatReply reply) {
      _sessionId = reply.sessionId;
      addTranscript(reply.transcript);
      final response = ChatMessage(
        text: reply.response,
        role: ChatRole.assistant,
        sources: reply.sources,
        safetyNotice: reply.safetyNotice,
      );
      if (_responseIndex == null) {
        _responseIndex = _messages.length;
        _messages.add(response);
      } else {
        _messages[_responseIndex!] = response;
      }
      _pendingMessage = null;
    }

    try {
      final repository = _repository;
      if (repository is StreamingChatRepository) {
        final stream = audio == null
            ? repository.streamMessage(
                message!,
                sessionId: _sessionId,
                cancellation: cancellation,
              )
            : repository.streamAudio(
                audio,
                fileName: fileName!,
                sessionId: _sessionId,
                cancellation: cancellation,
              );
        bool finished = false;
        bool safetyNotice = false;
        await for (final event in stream) {
          if (_disposed || operation != _operation) return transcriptAdded;
          switch (event) {
            case ChatStreamStart():
              _sessionId = event.sessionId;
              safetyNotice = event.safetyNotice;
              addTranscript(event.transcript);
            case ChatStreamDelta():
              if (event.text.isEmpty) continue;
              final index = _responseIndex;
              final text = index == null
                  ? event.text
                  : _messages[index].text + event.text;
              final response = ChatMessage(
                text: text,
                role: ChatRole.assistant,
                isStreaming: true,
                safetyNotice: safetyNotice,
              );
              if (index == null) {
                _responseIndex = _messages.length;
                _messages.add(response);
              } else {
                _messages[index] = response;
              }
            case ChatStreamComplete():
              complete(event.reply);
              finished = true;
          }
          notifyListeners();
        }
        if (!finished) {
          throw const ApiException(
            'Mira’s response was interrupted. Please try again.',
          );
        }
      } else {
        final reply = audio == null
            ? await repository.sendMessage(message!, sessionId: _sessionId)
            : await repository.sendAudio(
                audio,
                fileName: fileName!,
                sessionId: _sessionId,
              );
        if (_disposed || operation != _operation) return transcriptAdded;
        complete(reply);
      }
      return true;
    } on ApiException catch (exception) {
      if (!_disposed && operation == _operation) _error = exception.message;
      return transcriptAdded;
    } catch (_) {
      if (!_disposed && operation == _operation) {
        _error = 'Mira could not finish this response. Please try again.';
      }
      return transcriptAdded;
    } finally {
      cancellation.cancel();
      if (!_disposed && operation == _operation) {
        _markInterrupted();
        _isSending = false;
        _cancellation = null;
        notifyListeners();
      }
    }
  }

  void _markInterrupted() {
    final index = _responseIndex;
    if (index == null || !_messages[index].isStreaming) return;
    final response = _messages[index];
    _messages[index] = ChatMessage(
      text: response.text,
      role: ChatRole.assistant,
      safetyNotice: response.safetyNotice,
      interrupted: true,
    );
  }

  void stopResponse() {
    if (!_isSending) return;
    ++_operation;
    _cancellation?.cancel();
    _cancellation = null;
    _markInterrupted();
    _pendingMessage = null;
    _isSending = false;
    _error = null;
    notifyListeners();
  }

  void startNewConversation() {
    stopResponse();
    _sessionId = null;
    _pendingMessage = null;
    _responseIndex = null;
    _error = null;
    _messages
      ..clear()
      ..add(_greeting);
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    ++_operation;
    _cancellation?.cancel();
    super.dispose();
  }
}
