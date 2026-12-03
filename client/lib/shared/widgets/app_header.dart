import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/app_theme.dart';
import '../../core/state/wellbeing_store.dart';
import '../../features/care/presentation/care_screen.dart';
import '../../features/learn/presentation/learn_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/wellbeing/presentation/tools_screen.dart';
import 'wellness_ui.dart';

class AppHeader extends StatelessWidget {
  const AppHeader({required this.onOpenChat, super.key});
  final VoidCallback onOpenChat;
  @override
  Widget build(BuildContext context) {
    final store = context.watch<WellbeingStore>();
    return SafeArea(
      bottom: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        height: 80,
        decoration: const BoxDecoration(
          color: AppTheme.paper,
          border: Border(bottom: BorderSide(color: AppTheme.line, width: .6)),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandMark(size: 35),
                  if (MediaQuery.sizeOf(context).width > 600) ...[
                    const SizedBox(width: 10),
                    const Text(
                      'mindcare',
                      style: TextStyle(
                        color: AppTheme.deepForest,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Semantics(
              button: true,
              label: 'Open your profile',
              child: Tooltip(
                message: 'Your profile',
                child: InkWell(
                  onTap: () => showProfile(context),
                  borderRadius: BorderRadius.circular(30),
                  child: Container(
                    width: 54,
                    height: 54,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppTheme.green.withValues(alpha: .35),
                        width: 1.5,
                      ),
                    ),
                    child: CircleAvatar(
                      backgroundColor: AppTheme.mint,
                      child: Text(
                        store.displayName.characters.first.toUpperCase(),
                        style: const TextStyle(
                          color: AppTheme.leaf,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Search',
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const SearchScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.search_rounded),
                    color: AppTheme.mutedInk,
                    constraints: const BoxConstraints.tightFor(
                      width: 40,
                      height: 48,
                    ),
                    padding: EdgeInsets.zero,
                  ),
                  IconButton(
                    tooltip: 'Conversations',
                    onPressed: onOpenChat,
                    icon: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 23,
                    ),
                    color: AppTheme.mutedInk,
                    constraints: const BoxConstraints.tightFor(
                      width: 40,
                      height: 48,
                    ),
                    padding: EdgeInsets.zero,
                  ),
                  IconButton(
                    tooltip: 'Settings',
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const SettingsScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.settings_outlined),
                    color: AppTheme.mutedInk,
                    constraints: const BoxConstraints.tightFor(
                      width: 40,
                      height: 48,
                    ),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _query = '';
  final _controller = TextEditingController();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final matches = lessons
        .where(
          (lesson) => '${lesson.title} ${lesson.category} ${lesson.subtitle}'
              .toLowerCase()
              .contains(_query.toLowerCase()),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Find a little support')),
      body: WellnessPage(
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              labelText: 'Search MindCare',
              hintText: 'Sleep, stress, confidence…',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final topic in ['Sleep', 'Stress', 'Emotions'])
                ActionChip(
                  label: Text(topic),
                  onPressed: () {
                    _controller.text = topic;
                    setState(() => _query = topic);
                  },
                ),
            ],
          ),
          const SizedBox(height: 26),
          const SectionTitle('Helpful reads'),
          if (matches.isEmpty)
            const Text(
              'No matching reads yet. Try “sleep”, “stress”, or “emotions”.',
            ),
          for (final lesson in matches)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SurfaceCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: CircleAvatar(
                    backgroundColor: lesson.color,
                    child: Icon(lesson.icon, color: AppTheme.leaf),
                  ),
                  title: Text(lesson.title),
                  subtitle: Text(lesson.category),
                  trailing: const Icon(Icons.arrow_forward_rounded, size: 18),
                  onTap: () => openLesson(context, lesson),
                ),
              ),
            ),
          const SizedBox(height: 16),
          SurfaceCard(
            color: AppTheme.mint,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const ToolsScreen()),
            ),
            child: const Row(
              children: [
                Icon(Icons.spa_outlined, color: AppTheme.leaf),
                SizedBox(width: 14),
                Expanded(child: Text('Looking for breathing or grounding?')),
                Icon(Icons.arrow_forward_rounded, size: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
