import 'package:flutter/material.dart';
import '../../../app/app_theme.dart';
import '../../../shared/widgets/wellness_ui.dart';

class GroundingScreen extends StatefulWidget {
  const GroundingScreen({super.key});
  @override
  State<GroundingScreen> createState() => _GroundingScreenState();
}

class _GroundingScreenState extends State<GroundingScreen> {
  int _step = 0;
  static const _steps = [
    (
      '5',
      'things you can see',
      'Look around slowly. A leaf, a shape, a patch of light. Notice five things without needing to name them perfectly.',
      Icons.visibility_outlined,
    ),
    (
      '4',
      'things you can feel',
      'The floor beneath your feet, fabric against your skin, the chair supporting you. Notice what feels comfortable.',
      Icons.back_hand_outlined,
    ),
    (
      '3',
      'things you can hear',
      'A distant voice, a breeze, a quiet hum. Let the sounds come to you.',
      Icons.hearing_outlined,
    ),
    (
      '2',
      'things you can smell',
      'Notice a familiar scent in the air. You can skip this step if nothing comes to mind.',
      Icons.air_rounded,
    ),
    (
      '1',
      'thing you can taste',
      'Notice a taste, or imagine a familiar one. Take your time. There is no right answer.',
      Icons.restaurant_outlined,
    ),
  ];
  @override
  Widget build(BuildContext context) {
    final done = _step == _steps.length;
    final step = _steps[done ? 4 : _step];
    return Scaffold(
      appBar: AppBar(title: const Text('Find your grounding')),
      body: WellnessPage(
        children: [
          PageIntro(
            eyebrow: done ? 'A little more present' : '5 · 4 · 3 · 2 · 1',
            title: done
                ? 'Welcome back\nto this moment.'
                : 'Notice what’s\naround you.',
            description: done
                ? 'You made a little space for yourself. Take the next moment at your own pace.'
                : 'You can skip any sense or stop whenever you like.',
          ),
          LinearProgressIndicator(
            value: _step / 5,
            backgroundColor: AppTheme.line,
            borderRadius: BorderRadius.circular(5),
            minHeight: 5,
          ),
          const SizedBox(height: 30),
          SurfaceCard(
            color: AppTheme.mint,
            child: Column(
              children: [
                const SizedBox(height: 12),
                Icon(
                  done ? Icons.check_circle_outline_rounded : step.$4,
                  size: 48,
                  color: AppTheme.forest,
                ),
                const SizedBox(height: 24),
                Text(
                  done ? 'Here. Now.' : step.$1,
                  style: const TextStyle(
                    fontSize: 82,
                    height: 1,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.forest,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  done ? 'A small pause counts.' : step.$2,
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  done
                      ? 'This exercise is here whenever you want to come back.'
                      : step.$3,
                  style: Theme.of(context).textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => setState(() => done ? _step = 0 : _step++),
            child: Text(
              done
                  ? 'Begin again'
                  : _step == 4
                  ? 'Finish my pause'
                  : 'I’m ready for the next sense',
            ),
          ),
          if (!done)
            TextButton(
              onPressed: () => setState(() => _step++),
              child: const Text('Skip this sense'),
            ),
          if (done)
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to my day'),
            ),
        ],
      ),
    );
  }
}
