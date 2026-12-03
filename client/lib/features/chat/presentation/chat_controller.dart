import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../domain/chat_message.dart';
import '../domain/chat_repository.dart';
import '../domain/chat_stream.dart';

class ChatController extends ChangeNotifier {
  ChatController(this._repository) {
    if (_repository is ConversationRepository) unawaited(restoreConversation());
  }
  final ChatRepository _repository;
  static const _greeting = ChatMessage(
    text: "Hi, I’m Mira. I’m here to listen. What’s on your mind today?",
    role: ChatRole.assistant,
  );
  final List<ChatMessage> _messages = [_greeting];
  String? _sessionId;
  String? _pendingMessage;
  String? _pendingRequestId;
  static String _requestId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  String? _error;
  bool _isSending = false;
  bool _disposed = false;
  int _operation = 0;
  int? _responseIndex;
  ChatCancellation? _cancellation;
  ChatQuote? _replyTarget;
  ChatQuote? _pendingQuote;
  bool _isRestoring = false;
  bool _restoreFailed = false;
  bool _forgetFailed = false;
  bool _lastSubmissionWasAudio = false;
  bool get canSendMessage => !_isSending && !_isRestoring && !_restoreFailed;

  void dismissVoiceError() {
    if (_lastSubmissionWasAudio && !_isSending) {
      _error = null;
      notifyListeners();
    }
  }

  String? _memoryWarning;
  String? get memoryWarning => _memoryWarning;
  bool get isRestoring => _isRestoring;
  ChatQuote? get replyTarget => _replyTarget;
  bool get canForgetConversation =>
      _sessionId != null && _repository is ConversationRepository;

  void replyTo(ChatMessage message) {
    if (_isSending ||
        _isRestoring ||
        message.id == null ||
        message.isStreaming ||
        message.interrupted) {
      return;
    }
    _replyTarget = ChatQuote(
      messageId: message.id!,
      text: message.text,
      role: message.role,
    );
    notifyListeners();
  }

  void cancelReply() {
    _replyTarget = null;
    notifyListeners();
  }

  Future<void> restoreConversation() async {
    final repository = _repository;
    if (repository is! ConversationRepository || _isSending || _isRestoring) {
      return;
    }
    _isRestoring = true;
    final operation = ++_operation;
    try {
      final conversation = await repository.restoreConversation();
      if (_disposed || operation != _operation) return;
      _sessionId = conversation?.sessionId;
      _messages
        ..clear()
        ..add(_greeting);
      if (conversation != null) _messages.addAll(conversation.messages);
      if (conversation == null) await repository.rememberSession(null);
      _restoreFailed = false;
      _error = null;
    } catch (_) {
      if (!_disposed && operation == _operation) {
        _restoreFailed = true;
        _error =
            'Your conversation could not be restored. Check your connection and retry.';
      }
    } finally {
      if (!_disposed && operation == _operation) {
        _isRestoring = false;
        notifyListeners();
      }
    }
  }

  Future<void> _remember(String? sessionId) async {
    final repository = _repository;
    if (repository is! ConversationRepository) return;
    try {
      await repository.rememberSession(sessionId);
      if (!_disposed) _memoryWarning = null;
    } catch (_) {
      if (!_disposed) {
        _memoryWarning =
            'This conversation could not be saved on this device. Keep the app open and retry.';
      }
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> retrySavingMemory() => _remember(_sessionId);

  Future<bool> forgetConversation() async {
    final repository = _repository;
    final sessionId = _sessionId;
    if (repository is! ConversationRepository ||
        sessionId == null ||
        _isSending ||
        _isRestoring) {
      return false;
    }
    _isRestoring = true;
    _forgetFailed = false;
    notifyListeners();
    try {
      await repository.forgetConversation(sessionId);
      if (_disposed) return true;
      startNewConversation();
      return true;
    } catch (_) {
      if (!_disposed) {
        _forgetFailed = true;
        _error = 'Your conversation could not be deleted. Please try again.';
      }
      return false;
    } finally {
      if (!_disposed) {
        _isRestoring = false;
        notifyListeners();
      }
    }
  }

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isSending => _isSending;
  bool get isWaitingForResponse => _isSending && _responseIndex == null;
  String? get error => _error;

  Future<void> sendMessage(String input) async {
    final message = input.trim();
    if (message.isEmpty || _isSending || _isRestoring || _restoreFailed) return;
    _lastSubmissionWasAudio = false;
    _responseIndex = null;
    _pendingRequestId = _requestId();
    _pendingMessage = message;
    _pendingQuote = _replyTarget;
    _replyTarget = null;
    _messages.add(
      ChatMessage(text: message, role: ChatRole.user, replyTo: _pendingQuote),
    );
    await _submit(message);
  }

  Future<void> retryLastMessage() async {
    if (_restoreFailed) {
      await restoreConversation();
      return;
    }
    if (_forgetFailed) {
      await forgetConversation();
      return;
    }
    if (_pendingMessage == null || _isSending || _isRestoring) return;
    if (_responseIndex != null) _messages.removeAt(_responseIndex!);
    _responseIndex = null;
    await _submit(_pendingMessage!);
  }

  Future<bool> sendAudio(Uint8List audio, {required String fileName}) async {
    if (audio.isEmpty || _isSending || _isRestoring || _restoreFailed) {
      return false;
    }
    _lastSubmissionWasAudio = true;
    _pendingMessage = null;
    _pendingRequestId = _requestId();
    _pendingQuote = _replyTarget;
    _replyTarget = null;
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
    _forgetFailed = false;
    _error = null;
    notifyListeners();
    bool transcriptAdded = false;
    int? userIndex = audio == null ? _messages.length - 1 : null;
    String? responseMessageId;
    void addTranscript(String? transcript) {
      if (audio == null || transcriptAdded) return;
      if (transcript == null || transcript.trim().isEmpty) {
        throw const ApiException('No speech was detected. Please try again.');
      }
      userIndex = _messages.length;
      _messages.add(
        ChatMessage(
          text: transcript,
          role: ChatRole.user,
          replyTo: _pendingQuote,
        ),
      );
      // After transcription, retries use text so the voice turn is never duplicated.
      _pendingMessage = transcript;
      transcriptAdded = true;
    }

    void complete(ChatReply reply) {
      _sessionId = reply.sessionId;
      addTranscript(reply.transcript);
      if (userIndex != null) {
        _messages[userIndex!] = _messages[userIndex!].copyWith(
          id: reply.userMessageId,
        );
      }
      final response = ChatMessage(
        id: reply.responseMessageId,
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
                replyToMessageId: _pendingQuote?.messageId,
                requestId: _pendingRequestId,
                cancellation: cancellation,
              )
            : repository.streamAudio(
                audio,
                fileName: fileName!,
                sessionId: _sessionId,
                replyToMessageId: _pendingQuote?.messageId,
                requestId: _pendingRequestId,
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
              responseMessageId = event.responseMessageId;
              if (userIndex != null) {
                _messages[userIndex!] = _messages[userIndex!].copyWith(
                  id: event.userMessageId,
                );
              }
              await _remember(_sessionId);
              if (_disposed || operation != _operation) return transcriptAdded;
            case ChatStreamDelta():
              if (event.text.isEmpty) continue;
              final index = _responseIndex;
              final text = index == null
                  ? event.text
                  : _messages[index].text + event.text;
              final response = ChatMessage(
                id: responseMessageId,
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
      await _remember(_sessionId);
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
    _messages[index] = response.copyWith(isStreaming: false, interrupted: true);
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
    ++_operation;
    _isRestoring = false;
    _restoreFailed = false;
    _forgetFailed = false;
    _replyTarget = null;
    _pendingQuote = null;
    unawaited(_remember(null));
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
