import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_theme.dart';
import '../../../core/state/wellbeing_store.dart';
import '../../../shared/widgets/wellness_ui.dart';
import '../../care/presentation/care_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final store = context.watch<WellbeingStore>();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: WellnessPage(
        children: [
          const PageIntro(
            eyebrow: 'Make it feel like you',
            title: 'A little more\nyour way.',
            description: 'Small preferences for a more comfortable space.',
          ),
          SurfaceCard(
            color: AppTheme.mint,
            onTap: () => showProfile(context),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 27,
                  backgroundColor: AppTheme.lime,
                  child: Text(
                    store.displayName.characters.first.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 22,
                      color: AppTheme.deepForest,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.displayName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      const Text('Your name, intentions & privacy'),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppTheme.leaf),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const SectionTitle('Comfort & appearance', eyebrow: 'At your pace'),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  title: const Text('Daily inspiration'),
                  subtitle: const Text(
                    'Show the illustrated awareness collection on Today.',
                  ),
                  value: store.showInspiration,
                  onChanged: (v) => store.setPreference('showInspiration', v),
                ),
                const Divider(indent: 16, endIndent: 16),
                SwitchListTile.adaptive(
                  title: const Text('Larger text'),
                  subtitle: const Text(
                    'Make reading a little more comfortable.',
                  ),
                  value: store.largerText,
                  onChanged: (v) => store.setPreference('largerText', v),
                ),
                const Divider(indent: 16, endIndent: 16),
                SwitchListTile.adaptive(
                  title: const Text('Reduce motion'),
                  subtitle: const Text(
                    'Minimize interface transitions and animations.',
                  ),
                  value: store.reduceMotion,
                  onChanged: (v) => store.setPreference('reduceMotion', v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const SectionTitle('Your wellbeing, respected'),
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  leading: const Icon(
                    Icons.person_outline_rounded,
                    color: AppTheme.leaf,
                  ),
                  title: const Text('Profile & privacy'),
                  subtitle: const Text(
                    'Manage your information and local data',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showProfile(context),
                ),
                const Divider(height: 1, indent: 20, endIndent: 20),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  leading: const Icon(
                    Icons.favorite_outline_rounded,
                    color: AppTheme.leaf,
                  ),
                  title: const Text('Care & support'),
                  subtitle: const Text(
                    'Find your next step toward human support',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('Care & support')),
                        body: const CareScreen(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (store.storageError != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(store.storageError!),
            ),
          const SizedBox(height: 28),
          const Center(
            child: Text(
              'mindcare · Room to feel. Space to grow.',
              style: TextStyle(fontSize: 12, color: AppTheme.mutedInk),
            ),
          ),
        ],
      ),
    );
  }
}
