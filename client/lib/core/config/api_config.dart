import 'package:flutter/foundation.dart';

abstract final class ApiConfig {
  static const _override = String.fromEnvironment('API_BASE_URL');

  static Uri get baseUri {
    if (_override.isNotEmpty) {
      return Uri.parse(_override);
    }

    if (kIsWeb) {
      return Uri.parse('https://elba-submedial-kneelingly.ngrok-free.dev');
    }

    return switch (defaultTargetPlatform) {
      TargetPlatform.android => Uri.parse('https://elba-submedial-kneelingly.ngrok-free.dev'),
      _ => Uri.parse('https://elba-submedial-kneelingly.ngrok-free.dev'),
    };
  }
}
