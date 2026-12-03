import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/chat/domain/chat_repository.dart';
import '../core/state/wellbeing_store.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import 'app_theme.dart';
import 'home_shell.dart';

class MindCareApp extends StatelessWidget {
  const MindCareApp({
    required this.chatRepository,
    required this.wellbeingStore,
    super.key,
  });

  final ChatRepository chatRepository;
  final WellbeingStore wellbeingStore;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ChatRepository>.value(value: chatRepository),
        ChangeNotifierProvider<WellbeingStore>.value(value: wellbeingStore),
      ],
      child: MaterialApp(
        title: 'MindCare',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: Consumer<WellbeingStore>(
          builder: (_, store, child) =>
              store.onboarded ? const HomeShell() : const OnboardingScreen(),
        ),
      ),
    );
  }
}
