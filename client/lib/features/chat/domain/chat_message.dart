enum ChatRole { user, assistant }

class SourceReference {
  const SourceReference({required this.name, this.page});

  final String name;
  final int? page;
}

class ChatQuote {
  const ChatQuote({
    required this.messageId,
    required this.text,
    required this.role,
  });
  final String messageId;
  final String text;
  final ChatRole role;
  String get author => role == ChatRole.assistant ? 'Mira' : 'You';
}

class ChatConversation {
  const ChatConversation({required this.sessionId, required this.messages});
  final String sessionId;
  final List<ChatMessage> messages;
}

class ChatMessage {
  const ChatMessage({
    required this.text,
    required this.role,
    this.sources = const [],
    this.safetyNotice = false,
    this.isStreaming = false,
    this.interrupted = false,
    this.id,
    this.replyTo,
  });

  final String text;
  final ChatRole role;
  final String? id;
  final ChatQuote? replyTo;
  final List<SourceReference> sources;
  final bool safetyNotice;
  final bool isStreaming;
  final bool interrupted;

  bool get isUser => role == ChatRole.user;
  ChatMessage copyWith({
    String? id,
    String? text,
    bool? isStreaming,
    bool? interrupted,
  }) => ChatMessage(
    id: id ?? this.id,
    text: text ?? this.text,
    role: role,
    replyTo: replyTo,
    sources: sources,
    safetyNotice: safetyNotice,
    isStreaming: isStreaming ?? this.isStreaming,
    interrupted: interrupted ?? this.interrupted,
  );
}

class ChatReply {
  const ChatReply({
    required this.sessionId,
    required this.response,
    required this.sources,
    required this.safetyNotice,
    this.transcript,
    this.userMessageId,
    this.responseMessageId,
  });

  final String sessionId;
  final String response;
  final List<SourceReference> sources;
  final bool safetyNotice;
  final String? transcript;
  final String? userMessageId;
  final String? responseMessageId;
}
