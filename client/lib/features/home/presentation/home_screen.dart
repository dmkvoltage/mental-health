import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_theme.dart';
import '../../../core/state/wellbeing_store.dart';
import '../../../shared/widgets/wellness_ui.dart';
import '../../../shared/widgets/awareness_collection.dart';
import '../../journal/presentation/journal_screen.dart';
import '../../learn/presentation/learn_screen.dart';
import '../../care/presentation/care_screen.dart';
import '../../wellbeing/presentation/breathing_screen.dart';
import '../../wellbeing/presentation/grounding_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    required this.onOpenChat,
    required this.onOpenTools,
    this.onOpenLearn,
    this.onOpenJournal,
    this.onOpenCare,
    super.key,
  });
  final VoidCallback onOpenChat, onOpenTools;
  final VoidCallback? onOpenLearn, onOpenJournal, onOpenCare;
  @override
  Widget build(BuildContext context) {
    final store = context.watch<WellbeingStore>();
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    return WellnessPage(
      children: [
        Text(
          '$greeting, ${store.displayName} ☀',
          style: const TextStyle(fontSize: 14, color: AppTheme.mutedInk),
        ),
        const SizedBox(height: 8),
        Text(
          'Let’s make room for you.',
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontSize: 30),
        ),
        const SizedBox(height: 8),
        const Text('Your mind matters. Today, and every day.'),
        const SizedBox(height: 26),
        if (store.name.trim().isEmpty || store.goals.isEmpty) ...[
          const _ProfilePrompt(),
          const SizedBox(height: 20),
        ],
        _Hero(onOpenChat: onOpenChat),
        const SizedBox(height: 28),
        LayoutBuilder(
          builder: (context, bounds) {
            final checkin = SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'How are you feeling?',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      const Icon(
                        Icons.wb_sunny_outlined,
                        size: 21,
                        color: AppTheme.forest,
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    store.today == null
                        ? 'Take a breath. Check in with yourself.'
                        : 'You checked in today. You can always check in again.',
                  ),
                  const SizedBox(height: 14),
                  MoodPicker(
                    selected: store.today?.mood,
                    onChanged: (mood) => openCheckIn(context, mood: mood),
                  ),
                ],
              ),
            );
            final companion = SurfaceCard(
              color: AppTheme.lavender,
              onTap: onOpenChat,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.forum_outlined,
                        color: AppTheme.deepForest,
                        size: 28,
                      ),
                      Spacer(),
                      Eyebrow('AI companion'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'A little lighter,\none conversation at a time.',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Put your thoughts into words. Start wherever you are.',
                  ),
                  const SizedBox(height: 18),
                  const Row(
                    children: [
                      Text(
                        'Let’s talk',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.forest,
                        ),
                      ),
                      Spacer(),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 20,
                        color: AppTheme.forest,
                      ),
                    ],
                  ),
                ],
              ),
            );
            if (bounds.maxWidth > 730) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: checkin),
                  const SizedBox(width: 18),
                  Expanded(flex: 4, child: companion),
                ],
              );
            }
            return Column(
              children: [checkin, const SizedBox(height: 16), companion],
            );
          },
        ),
        const SizedBox(height: 30),
        SectionTitle(
          'Your daily dose of care',
          eyebrow: 'Small steps. Real moments.',
          action: 'See all',
          onAction: onOpenTools,
        ),
        LayoutBuilder(
          builder: (context, bounds) {
            final items = [
              (
                'Breathe & reset',
                '1 MIN · GUIDED EXERCISE',
                Icons.air_rounded,
                AppTheme.mint,
                () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const BreathingScreen(),
                  ),
                ),
              ),
              (
                'Find your grounding',
                '5 SENSES · AT YOUR PACE',
                Icons.spa_outlined,
                AppTheme.peach,
                () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const GroundingScreen(),
                  ),
                ),
              ),
              (
                'Let it out',
                'A MOMENT TO REFLECT',
                Icons.edit_note_rounded,
                const Color(0xFFF2ECCF),
                () => openCheckIn(
                  context,
                  prompt: 'What would help me feel a little lighter?',
                ),
              ),
            ];
            final wide = bounds.maxWidth > 600;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: items
                  .map(
                    (item) => SizedBox(
                      width: wide
                          ? (bounds.maxWidth - 24) / 3
                          : bounds.maxWidth,
                      child: SurfaceCard(
                        color: item.$4,
                        onTap: item.$5,
                        child: Row(
                          children: [
                            Icon(item.$3, size: 30, color: AppTheme.forest),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.$1,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  Text(
                                    item.$2,
                                    style: const TextStyle(
                                      fontSize: 9,
                                      letterSpacing: .7,
                                      color: AppTheme.mutedInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.arrow_outward_rounded,
                              size: 17,
                              color: AppTheme.forest,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 32),
        SectionTitle(
          'Understand your mind',
          eyebrow: 'A little learning goes a long way',
          action: 'Explore',
          onAction: onOpenLearn,
        ),
        LayoutBuilder(
          builder: (context, bounds) {
            final recommended = store.goals.contains('Sleep better')
                ? [lessons[1], lessons[0]]
                : [lessons[0], lessons[2]];
            return bounds.maxWidth > 550
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: LessonCard(lesson: recommended[0])),
                      const SizedBox(width: 16),
                      Expanded(child: LessonCard(lesson: recommended[1])),
                    ],
                  )
                : Column(
                    children: [
                      LessonCard(lesson: recommended[0]),
                      const SizedBox(height: 16),
                      LessonCard(lesson: recommended[1]),
                    ],
                  );
          },
        ),
        const SizedBox(height: 28),
        SurfaceCard(
          color: AppTheme.deepForest,
          onTap: onOpenCare,
          child: Row(
            children: [
              const Icon(
                Icons.volunteer_activism_outlined,
                color: AppTheme.lime,
                size: 32,
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'You don’t have to do this alone.',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 19,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Find your next step toward human support.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .8),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                color: AppTheme.lime,
                size: 20,
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        if (store.showInspiration) ...[
          const AwarenessCollection(),
          const SizedBox(height: 28),
        ],
        const Center(
          child: Text(
            'GROW AT YOUR OWN PACE',
            style: TextStyle(
              color: AppTheme.mutedInk,
              fontSize: 9,
              letterSpacing: 2.5,
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onOpenChat});
  final VoidCallback onOpenChat;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(30),
    child: Container(
      color: const Color(0xFFEAF1DC),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final wide = bounds.maxWidth > 660;
          final words = Padding(
            padding: EdgeInsets.all(wide ? 30 : 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Eyebrow('Your everyday mental wellbeing'),
                const SizedBox(height: 16),
                Text(
                  'A calmer mind.\nA little more you.',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontSize: wide ? 39 : 30,
                    height: 1.15,
                    letterSpacing: -1.1,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Pause, reflect, and reconnect.\nA little care can be a beautiful beginning.',
                  style: TextStyle(color: AppTheme.deepForest, height: 1.6),
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: onOpenChat,
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                  label: const Text('Start a conversation'),
                ),
              ],
            ),
          );
          return wide
              ? Row(
                  children: [
                    Expanded(child: words),
                    const Expanded(
                      child: SizedBox(height: 325, child: WellnessArt()),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 185, child: WellnessArt()),
                    words,
                  ],
                );
        },
      ),
    ),
  );
}

class _ProfilePrompt extends StatefulWidget {
  const _ProfilePrompt();
  @override
  State<_ProfilePrompt> createState() => _ProfilePromptState();
}

class _ProfilePromptState extends State<_ProfilePrompt> {
  bool _dismissed = false;
  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();
    final store = context.watch<WellbeingStore>();
    final progress =
        ((store.name.trim().isNotEmpty ? 1 : 0) +
            (store.goals.isNotEmpty ? 1 : 0)) /
        2;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Make this space yours',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Dismiss profile suggestion',
                onPressed: () => setState(() => _dismissed = true),
                icon: const Icon(Icons.close_rounded, size: 19),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: progress,
            color: AppTheme.green,
            backgroundColor: AppTheme.lime,
            borderRadius: BorderRadius.circular(10),
            minHeight: 6,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Add your name & intentions.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              TextButton(
                onPressed: () => showProfile(context),
                child: const Text('Personalize'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
