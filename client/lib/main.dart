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
  final httpClient = http.Client();
  final dataSource = ChatApiDataSource(
    client: httpClient,
    baseUri: ApiConfig.baseUri,
  );

  runApp(
    MindCareApp(
      chatRepository: ChatRepositoryImpl(dataSource, preferences: preferences),
      wellbeingStore: WellbeingStore(preferences),
    ),
  );
}
