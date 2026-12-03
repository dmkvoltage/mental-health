import 'dart:async';
import 'chat_message.dart';

class ChatCancellation {
  final _cancelled = Completer<void>();
  bool get isCancelled => _cancelled.isCompleted;
  Future<void> get whenCancelled => _cancelled.future;
  void cancel() {
    if (!_cancelled.isCompleted) _cancelled.complete();
  }
}

sealed class ChatStreamEvent {
  const ChatStreamEvent();
}

class ChatStreamStart extends ChatStreamEvent {
  const ChatStreamStart(
    this.sessionId, {
    this.transcript,
    this.safetyNotice = false,
  });
  final String sessionId;
  final String? transcript;
  final bool safetyNotice;
}

class ChatStreamDelta extends ChatStreamEvent {
  const ChatStreamDelta(this.text);
  final String text;
}

class ChatStreamComplete extends ChatStreamEvent {
  const ChatStreamComplete(this.reply);
  final ChatReply reply;
}
