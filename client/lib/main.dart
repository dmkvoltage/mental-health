import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'app/mindcare_app.dart';
import 'core/config/api_config.dart';
import 'core/state/wellbeing_store.dart';
import 'features/chat/data/chat_api_data_source.dart';
import 'features/chat/data/chat_repository_impl.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final identityKey = 'chat.identity.${ApiConfig.baseUri}';
  var conversationKey = preferences.getString(identityKey);
  if (conversationKey == null) {
    final random = Random.secure();
    conversationKey = base64Url
        .encode(List<int>.generate(32, (_) => random.nextInt(256)))
        .replaceAll('=', '');
    if (!await preferences.setString(identityKey, conversationKey)) {
      throw StateError('Conversation identity could not be saved.');
    }
  }
  final httpClient = http.Client();
  final dataSource = ChatApiDataSource(
    client: httpClient,
    baseUri: ApiConfig.baseUri,
    headers: {'X-Conversation-Key': conversationKey},
  );

  runApp(
    MindCareApp(
      chatRepository: ChatRepositoryImpl(dataSource, preferences: preferences),
      wellbeingStore: WellbeingStore(preferences),
    ),
  );
}
