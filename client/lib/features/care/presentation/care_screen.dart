import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_theme.dart';
import '../../../core/state/wellbeing_store.dart';
import '../../../shared/widgets/wellness_ui.dart';
import '../../wellbeing/presentation/grounding_screen.dart';

class CareScreen extends StatelessWidget {
  const CareScreen({super.key});
  @override
  Widget build(BuildContext context) => WellnessPage(
    children: [
      const PageIntro(
        eyebrow: 'Care & connection',
        title: 'Support is a strength.\nYou deserve it.',
        description:
            'Find a human connection and take the next step toward care.',
      ),
      ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: const SizedBox(
          height: 210,
          child: WellnessArt(asset: 'assets/images/mindcare-connection.webp'),
        ),
      ),
      const SizedBox(height: 26),
      SurfaceCard(
        color: AppTheme.mint,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.volunteer_activism_outlined,
              size: 34,
              color: AppTheme.forest,
            ),
            const SizedBox(height: 16),
            Text(
              'Find professional support',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            const Text(
              'A qualified professional can help you understand what you’re going through and explore care that fits your needs. A primary care clinic is a good place to start.',
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () =>
                  openResource(context, 'https://app.waspito.com/'),
              icon: const Icon(Icons.open_in_new_rounded, size: 17),
              label: const Text('Explore care on Waspito'),
            ),
            const SizedBox(height: 12),
            const Text(
              'Opens an independent service. Check provider qualifications, location, availability, and fees. MindCare does not book appointments or share your journal.',
              style: TextStyle(
                fontSize: 12,
                height: 1.6,
                color: AppTheme.mutedInk,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 28),
      const SectionTitle(
        'Make the first step smaller',
        eyebrow: 'You can start here',
      ),
      const _CareStep(
        number: '01',
        title: 'Talk with someone you trust',
        text:
            '“I’ve been having a difficult time. Could you listen for a few minutes?” You can ask for company without having all the words.',
      ),
      const _CareStep(
        number: '02',
        title: 'Prepare for a care visit',
        text:
            'Note what has changed, how long it has been happening, and what you want help with. Ask about privacy, costs, and your care options.',
      ),
      const _CareStep(
        number: '03',
        title: 'Take things one step at a time',
        text:
            'You can bring someone you trust to an appointment. If a service is not the right fit, ask about other available support.',
      ),
      const SizedBox(height: 18),
      SurfaceCard(
        color: AppTheme.peach,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.health_and_safety_outlined,
                  color: Color(0xFF87442E),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Need help right now?',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 19,
                      color: AppTheme.ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'If you or someone else is in immediate danger, contact local emergency services or go to the nearest emergency department. If possible, ask someone you trust to stay with you.',
            ),
            const SizedBox(height: 12),
            const Text(
              'MindCare’s AI chat is not an emergency or crisis service.',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const GroundingScreen(),
                ),
              ),
              icon: const Icon(Icons.spa_outlined, size: 18),
              label: const Text('A grounding exercise while you seek help'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      const Text(
        'There is no in-app community or clinician messaging service yet. These resources help you connect with support outside MindCare.',
        style: TextStyle(fontSize: 12, height: 1.6, color: AppTheme.mutedInk),
      ),
    ],
  );
}

class _CareStep extends StatelessWidget {
  const _CareStep({
    required this.number,
    required this.title,
    required this.text,
  });
  final String number, title, text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: AppTheme.mint,
          child: Text(
            number,
            style: const TextStyle(
              color: AppTheme.forest,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 7),
              Text(text, style: const TextStyle(height: 1.7)),
            ],
          ),
        ),
      ],
    ),
  );
}

void showProfile(BuildContext context) => Navigator.push(
  context,
  MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
);

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final store = context.watch<WellbeingStore>();
    return Scaffold(
      appBar: AppBar(title: const Text('Your space')),
      body: WellnessPage(
        children: [
          PageIntro(
            eyebrow: 'A little about you',
            title: 'Hello, ${store.displayName}.',
            description: 'Your intentions, your reflections, your choice.',
          ),
          SurfaceCard(
            color: AppTheme.mint,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Eyebrow('Your intentions'),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: store.goals
                      .map(
                        (goal) => Chip(
                          label: Text(goal),
                          backgroundColor: Colors.white,
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 16),
                TextButton.icon(
                  onPressed: () async {
                    final name = TextEditingController(text: store.name);
                    final goals = store.goals.toSet();
                    final save = await showDialog<bool>(
                      context: context,
                      builder: (context) => StatefulBuilder(
                        builder: (context, update) => AlertDialog(
                          title: const Text('Make this space yours'),
                          content: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextField(
                                  controller: name,
                                  maxLength: 40,
                                  decoration: const InputDecoration(
                                    labelText: 'Your name',
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Wrap(
                                  spacing: 6,
                                  children:
                                      [
                                            'Feel calmer',
                                            'Sleep better',
                                            'Understand my emotions',
                                            'Build confidence',
                                            'Find support',
                                            'Create healthy habits',
                                          ]
                                          .map(
                                            (goal) => FilterChip(
                                              label: Text(goal),
                                              selected: goals.contains(goal),
                                              onSelected: (v) => update(() {
                                                v
                                                    ? goals.add(goal)
                                                    : goals.remove(goal);
                                              }),
                                            ),
                                          )
                                          .toList(),
                                ),
                              ],
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Save'),
                            ),
                          ],
                        ),
                      ),
                    );
                    if (save == true) {
                      await store.completeOnboarding(name.text, goals.toList());
                    }
                    // Dialog routes can animate after their result is returned.
                    await Future<void>.delayed(
                      const Duration(milliseconds: 300),
                    );
                    name.dispose();
                  },
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit name & intentions'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionTitle('Your data, explained'),
          const SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Journal & check-ins',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Stored in this device’s app preferences. MindCare does not encrypt this storage or send it to the chat server. People with access to your device or browser may be able to read it.',
                ),
                SizedBox(height: 20),
                Text(
                  'AI conversations',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Messages are sent to the MindCare server and its AI provider to generate replies. Voice recordings are sent for transcription after you choose to send. The journal is separate from chat.',
                ),
                SizedBox(height: 20),
                Text(
                  'About MindCare',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'A companion for mental wellbeing, education, and reflection. It does not diagnose, prescribe, or replace a qualified professional.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () async {
              final clear = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Clear your data on this device?'),
                  content: const Text(
                    'This deletes your reflections, bookmarks, name, and intentions and returns you to onboarding. It cannot be undone. Server chat sessions are separate.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Keep my data'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Clear local data'),
                    ),
                  ],
                ),
              );
              if (clear == true) {
                await store.clearPersonalData();
                if (context.mounted && !store.onboarded) {
                  Navigator.popUntil(context, (route) => route.isFirst);
                }
              }
            },
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Clear my local data'),
          ),
          if (store.storageError != null) Text(store.storageError!),
        ],
      ),
    );
  }
}
