import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/network/api_exception.dart';

/// A per-device credential shared by every text, voice and history request.
Future<String> loadConversationKey(
  Uri baseUri, {
  SharedPreferences? preferences,
}) async {
  try {
    final store = preferences ?? await SharedPreferences.getInstance();
    final storageKey = 'chat.identity.$baseUri';
    final stored = store.getString(storageKey);
    if (stored != null && RegExp(r'^[A-Za-z0-9_-]{40,128}$').hasMatch(stored)) {
      return stored;
    }
    final random = Random.secure();
    final key = base64Url
        .encode(List<int>.generate(32, (_) => random.nextInt(256)))
        .replaceAll('=', '');
    if (!await store.setString(storageKey, key)) {
      throw const ApiException(
        'Your conversation identity could not be saved. Please retry.',
      );
    }
    return key;
  } catch (_) {
    throw const ApiException(
      'Your conversation identity could not be loaded. Please retry.',
    );
  }
}
