import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../../core/network/api_exception.dart';
import '../domain/chat_message.dart';
import '../domain/chat_stream.dart';

class ChatApiDataSource {
  const ChatApiDataSource({required this.client, required this.baseUri});

  final http.Client client;
  final Uri baseUri;

  Future<ChatReply> sendMessage(String message, {String? sessionId}) async {
    final requestBody = <String, Object>{
      'message': message,
      'session_id': ?sessionId,
    };

    try {
      final response = await client
          .post(
            baseUri.resolve('/api/chat'),
            headers: const {'content-type': 'application/json'},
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
    required ChatCancellation cancellation,
  }) {
    final request =
        http.AbortableRequest(
            'POST',
            baseUri.resolve('/api/chat/stream'),
            abortTrigger: cancellation.whenCancelled,
          )
          ..headers.addAll({
            'content-type': 'application/json',
            'accept': 'text/event-stream',
          })
          ..body = jsonEncode({'message': message, 'session_id': ?sessionId});
    return _readStream(request, cancellation: cancellation);
  }

  Stream<ChatStreamEvent> streamAudio(
    Uint8List audio, {
    required String fileName,
    String? sessionId,
    required ChatCancellation cancellation,
  }) {
    final request =
        http.AbortableMultipartRequest(
            'POST',
            baseUri.resolve('/api/chat/audio'),
            abortTrigger: cancellation.whenCancelled,
          )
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
    return _readStream(request, cancellation: cancellation, isAudio: true);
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
    );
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
      503 =>
        'The chat service is temporarily unavailable. Please try again shortly.',
      502 when isAudio =>
        'Voice transcription is temporarily unavailable. Please try again.',
      _ => 'MindCare could not reply right now. Please try again.',
    };
  }
}
