import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../../core/network/api_exception.dart';
import '../domain/chat_message.dart';
import '../domain/chat_stream.dart';
import 'conversation_identity.dart';

class ChatApiDataSource {
  const ChatApiDataSource({
    required this.client,
    required this.baseUri,
    this.headers = const {},
  });

  final Map<String, String> headers;

  final http.Client client;
  final Uri baseUri;

  Future<Map<String, String>> _requestHeaders() async {
    final existing =
        headers['X-Conversation-Key'] ?? headers['x-conversation-key'];
    if (existing != null) return headers;
    return {
      ...headers,
      'X-Conversation-Key': await loadConversationKey(baseUri),
    };
  }

  Future<ChatReply> sendMessage(String message, {String? sessionId}) async {
    final requestBody = <String, Object>{
      'message': message,
      'session_id': ?sessionId,
    };

    try {
      final response = await client
          .post(
            baseUri.resolve('/api/chat'),
            headers: {
              ...await _requestHeaders(),
              'content-type': 'application/json',
            },
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 45));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(_messageForStatus(response.statusCode));
      }

      return _parseReply(response.body);
    } on TimeoutException {
      throw const ApiException(
        'The support service is taking too long to respond. Please try again.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Could not connect to MindCare. Check that the server is running.',
      );
    } on FormatException {
      throw const ApiException(
        'The server returned a response that could not be read.',
      );
    }
  }

  Future<ChatReply> sendAudio(
    Uint8List audio, {
    required String fileName,
    String? sessionId,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      baseUri.resolve('/api/chat/audio'),
    );
    request.headers.addAll(await _requestHeaders());
    if (sessionId != null) {
      request.fields['session_id'] = sessionId;
    }
    request.files.add(
      http.MultipartFile.fromBytes(
        'audio',
        audio,
        filename: fileName,
        contentType: MediaType('audio', 'wav'),
      ),
    );

    try {
      final streamedResponse = await client
          .send(request)
          .timeout(const Duration(seconds: 90));
      final response = await http.Response.fromStream(
        streamedResponse,
      ).timeout(const Duration(seconds: 90));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          _messageForStatus(response.statusCode, isAudio: true),
        );
      }

      return _parseReply(response.body, requireTranscript: true);
    } on TimeoutException {
      throw const ApiException(
        'Voice transcription is taking too long. Please try again.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Could not connect to MindCare. Check that the server is running.',
      );
    } on FormatException {
      throw const ApiException(
        'The server returned a response that could not be read.',
      );
    }
  }

  Stream<ChatStreamEvent> streamMessage(
    String message, {
    String? sessionId,
    String? replyToMessageId,
    String? requestId,
    required ChatCancellation cancellation,
  }) async* {
    final request =
        http.AbortableRequest(
            'POST',
            baseUri.resolve('/api/chat/stream'),
            abortTrigger: cancellation.whenCancelled,
          )
          ..headers.addAll({
            ...await _requestHeaders(),
            'content-type': 'application/json',
            'accept': 'text/event-stream',
          })
          ..body = jsonEncode({
            'message': message,
            'session_id': ?sessionId,
            'reply_to_message_id': ?replyToMessageId,
            'request_id': ?requestId,
          });
    yield* _readStream(request, cancellation: cancellation);
  }

  Stream<ChatStreamEvent> streamAudio(
    Uint8List audio, {
    required String fileName,
    String? sessionId,
    String? replyToMessageId,
    String? requestId,
    required ChatCancellation cancellation,
  }) async* {
    final request =
        http.AbortableMultipartRequest(
            'POST',
            baseUri.resolve('/api/chat/audio'),
            abortTrigger: cancellation.whenCancelled,
          )
          ..headers.addAll(await _requestHeaders())
          ..fields['stream'] = 'true'
          ..headers['accept'] = 'text/event-stream'
          ..files.add(
            http.MultipartFile.fromBytes(
              'audio',
              audio,
              filename: fileName,
              contentType: MediaType('audio', 'wav'),
            ),
          );
    if (sessionId != null) request.fields['session_id'] = sessionId;
    if (replyToMessageId != null) {
      request.fields['reply_to_message_id'] = replyToMessageId;
    }
    if (requestId != null) request.fields['request_id'] = requestId;
    yield* _readStream(request, cancellation: cancellation, isAudio: true);
  }

  Stream<ChatStreamEvent> _readStream(
    http.BaseRequest request, {
    required ChatCancellation cancellation,
    bool isAudio = false,
  }) async* {
    try {
      final response = await client
          .send(request)
          .timeout(const Duration(seconds: 60));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        await response.stream.drain<void>().timeout(
          const Duration(seconds: 15),
        );
        throw ApiException(
          _messageForStatus(response.statusCode, isAudio: isAudio),
        );
      }
      if (!(response.headers['content-type'] ?? '').contains(
        'text/event-stream',
      )) {
        throw const ApiException(
          'The server could not stream this response. Please restart the updated server.',
        );
      }
      final lines = response.stream
          .timeout(const Duration(seconds: 60))
          .transform(utf8.decoder)
          .transform(const LineSplitter());
      final data = <String>[];
      var started = false;
      await for (final line in lines) {
        if (cancellation.isCancelled) return;
        if (line.startsWith('data:')) {
          data.add(line.substring(5).trimLeft());
        } else if (line.isEmpty && data.isNotEmpty) {
          final value = jsonDecode(data.join('\n'));
          data.clear();
          if (value is! Map<String, dynamic>) throw const FormatException();
          switch (value['type']) {
            case 'start':
              if (started ||
                  value['session_id'] is! String ||
                  value['safety_notice'] is! bool ||
                  (value['transcript'] != null &&
                      value['transcript'] is! String)) {
                throw const FormatException();
              }
              started = true;
              yield ChatStreamStart(
                value['session_id'] as String,
                transcript: value['transcript'] as String?,
                userMessageId: value['user_message_id'] as String?,
                responseMessageId: value['response_message_id'] as String?,
                safetyNotice: value['safety_notice'] as bool,
              );
            case 'delta':
              if (!started || value['delta'] is! String) {
                throw const FormatException();
              }
              yield ChatStreamDelta(value['delta'] as String);
            case 'done':
              if (!started) throw const FormatException();
              yield ChatStreamComplete(
                _parseReply(jsonEncode(value), requireTranscript: isAudio),
              );
              return;
            case 'error':
              throw const ApiException(
                'Mira’s response was interrupted. Please try again.',
              );
            default:
              throw const FormatException();
          }
        }
      }
      if (!cancellation.isCancelled) {
        throw const ApiException(
          'The connection ended before Mira finished. Please try again.',
        );
      }
    } on TimeoutException {
      cancellation.cancel();
      throw const ApiException(
        'Mira is taking too long to respond. Please try again.',
      );
    } on http.RequestAbortedException {
      if (!cancellation.isCancelled) {
        throw const ApiException(
          'The response was interrupted. Please try again.',
        );
      }
    } on http.ClientException {
      throw const ApiException(
        'Could not connect to Mira. Check your connection and try again.',
      );
    } on FormatException {
      throw const ApiException(
        'The response stream could not be read. Please try again.',
      );
    } finally {
      cancellation.cancel();
    }
  }

  ChatReply _parseReply(String body, {bool requireTranscript = false}) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException(
        'The server returned a response in an unexpected format.',
      );
    }

    final sessionId = decoded['session_id'];
    final answer = decoded['response'];
    final rawSources = decoded['sources'];
    final safetyNotice = decoded['safety_notice'];
    final transcript = decoded['transcript'];

    if (sessionId is! String ||
        answer is! String ||
        rawSources is! List ||
        safetyNotice is! bool ||
        (requireTranscript && transcript is! String) ||
        (transcript != null && transcript is! String)) {
      throw const ApiException(
        'The server returned a response in an unexpected format.',
      );
    }

    final sources = <SourceReference>[];
    for (final rawSource in rawSources) {
      if (rawSource is! Map<String, dynamic>) {
        throw const ApiException(
          'The server returned a response in an unexpected format.',
        );
      }

      final sourceName = rawSource['source'];
      final page = rawSource['page'];
      if (sourceName is! String || (page != null && page is! int)) {
        throw const ApiException(
          'The server returned a response in an unexpected format.',
        );
      }

      sources.add(
        SourceReference(
          name: sourceName,
          page: page == null ? null : page as int,
        ),
      );
    }

    return ChatReply(
      sessionId: sessionId,
      response: answer,
      sources: List.unmodifiable(sources),
      safetyNotice: safetyNotice,
      transcript: transcript as String?,
      userMessageId: decoded['user_message_id'] as String?,
      responseMessageId: decoded['response_message_id'] as String?,
    );
  }

  Future<ChatConversation?> readConversation(String id) async {
    try {
      final response = await client
          .get(
            baseUri.resolve('/api/sessions/$id'),
            headers: await _requestHeaders(),
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode == 404) return null;
      if (response.statusCode != 200) {
        throw const ApiException(
          'Your conversation could not be restored. Please retry.',
        );
      }
      final data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final messages = <ChatMessage>[];
      final lookup = <String, ChatMessage>{};
      for (final raw in data['messages'] as List) {
        final item = raw as Map<String, dynamic>;
        final target = lookup[item['reply_to_message_id']];
        final message = ChatMessage(
          id: item['message_id'] as String,
          text: item['content'] as String,
          role: item['role'] == 'user' ? ChatRole.user : ChatRole.assistant,
          safetyNotice: item['safety_notice'] as bool? ?? false,
          sources: (item['sources'] as List? ?? [])
              .map(
                (source) => SourceReference(
                  name: source['source'] as String,
                  page: source['page'] as int?,
                ),
              )
              .toList(),
          replyTo: target == null
              ? null
              : ChatQuote(
                  messageId: target.id!,
                  text: target.text,
                  role: target.role,
                ),
        );
        messages.add(message);
        lookup[message.id!] = message;
      }
      return ChatConversation(
        sessionId: data['session_id'] as String,
        messages: messages,
      );
    } catch (_) {
      throw const ApiException(
        'Your conversation could not be restored. Check your connection and retry.',
      );
    }
  }

  Future<void> deleteConversation(String id) async {
    try {
      final response = await client
          .delete(
            baseUri.resolve('/api/sessions/$id'),
            headers: await _requestHeaders(),
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 204 && response.statusCode != 404) {
        throw const ApiException(
          'Your conversation could not be deleted. Please retry.',
        );
      }
    } catch (_) {
      throw const ApiException(
        'Your conversation could not be deleted. Check your connection and retry.',
      );
    }
  }

  String _messageForStatus(int statusCode, {bool isAudio = false}) {
    return switch (statusCode) {
      404 => 'This conversation is no longer available. Start a new one.',
      413 when isAudio =>
        'That recording is too large. Please record a shorter message.',
      415 when isAudio =>
        'That audio format is not supported. Please try again.',
      422 when isAudio =>
        'We could not transcribe that recording. Try speaking clearly and again.',
      422 => 'Please check your message and try again.',
      401 =>
        'Your conversation connection needs to be refreshed. Close and reopen the app, then retry.',
      503 =>
        'The chat service is temporarily unavailable. Please try again shortly.',
      502 when isAudio =>
        'Voice transcription is temporarily unavailable. Please try again.',
      _ => 'MindCare could not reply right now. Please try again.',
    };
  }
}
