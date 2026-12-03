import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/chat/domain/chat_repository.dart';
import '../core/state/wellbeing_store.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/startup/presentation/startup_screen.dart';
import 'app_theme.dart';
import 'home_shell.dart';

class MindCareApp extends StatelessWidget {
  const MindCareApp({
    required this.chatRepository,
    required this.wellbeingStore,
    this.showStartup = true,
    super.key,
  });

  final ChatRepository chatRepository;
  final WellbeingStore wellbeingStore;
  final bool showStartup;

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
        builder: (context, child) => Consumer<WellbeingStore>(
          builder: (context, store, _) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                disableAnimations:
                    media.disableAnimations || store.reduceMotion,
                textScaler: store.largerText
                    ? TextScaler.linear(media.textScaler.scale(1) * 1.15)
                    : media.textScaler,
              ),
              child: child!,
            );
          },
        ),
        home: StartupGate(
          enabled: showStartup,
          child: Consumer<WellbeingStore>(
            builder: (_, store, child) =>
                store.onboarded ? const HomeShell() : const OnboardingScreen(),
          ),
        ),
      ),
    );
  }
}
