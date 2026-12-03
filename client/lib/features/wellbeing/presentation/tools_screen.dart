import 'package:flutter/material.dart';
import '../../../app/app_theme.dart';
import '../../../shared/widgets/wellness_ui.dart';
import '../../journal/presentation/journal_screen.dart';
import '../../learn/presentation/learn_screen.dart';
import 'breathing_screen.dart';
import 'grounding_screen.dart';
import '../../calendar/presentation/awareness_calendar_screen.dart';

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Your wellbeing toolkit')),
    body: WellnessPage(
      children: [
        const PageIntro(
          eyebrow: 'A pause with a purpose',
          title: 'Come back\nto this moment.',
          description:
              'Choose a gentle practice. No experience needed, and no pressure to get it right.',
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: const SizedBox(height: 180, child: WellnessArt()),
        ),
        const SizedBox(height: 24),
        _tool(
          context,
          'Awareness calendar',
          'DATES THAT MATTER · ALL YEAR',
          'Explore mental health and wellbeing dates for everyone, with focus filters and verified sources.',
          Icons.calendar_month_outlined,
          AppTheme.mint,
          () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => const AwarenessCalendarScreen(),
            ),
          ),
        ),
        _tool(
          context,
          'Breathing space',
          '1 MIN · A GENTLE RESET',
          'Follow a slow, comfortable rhythm. Find a little space between one thought and the next.',
          Icons.air_rounded,
          AppTheme.mint,
          () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const BreathingScreen()),
          ),
        ),
        _tool(
          context,
          'Find your grounding',
          '5 SENSES · AT YOUR PACE',
          'Reconnect with the world around you, one small detail at a time.',
          Icons.spa_outlined,
          AppTheme.peach,
          () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const GroundingScreen()),
          ),
        ),
        _tool(
          context,
          'A gratitude moment',
          'JOURNAL · REFLECTION',
          'Notice one small thing that brought comfort, connection, or a little joy.',
          Icons.wb_sunny_outlined,
          const Color(0xFFF3EBCF),
          () => openCheckIn(
            context,
            prompt: 'One small thing I’m grateful for today…',
          ),
        ),
        _tool(
          context,
          'Wind down gently',
          '3 MIN · SLEEP & REST',
          'Learn a few small ways to make room for rest at the end of your day.',
          Icons.nights_stay_outlined,
          AppTheme.lavender,
          () => openLesson(context, lessons[1]),
        ),
        const SizedBox(height: 10),
        const Text(
          'Choose a pace that feels comfortable. Breathe naturally if following a rhythm feels uncomfortable, and stop any practice whenever you need to.',
          style: TextStyle(color: AppTheme.mutedInk, fontSize: 13, height: 1.6),
        ),
      ],
    ),
  );
  Widget _tool(
    BuildContext context,
    String title,
    String label,
    String description,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: SurfaceCard(
      color: color,
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 35, color: AppTheme.forest),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow(label),
                const SizedBox(height: 8),
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 7),
                Text(description),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const Icon(
            Icons.arrow_forward_rounded,
            size: 20,
            color: AppTheme.forest,
          ),
        ],
      ),
    ),
  );
}
