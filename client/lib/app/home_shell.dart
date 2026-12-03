import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../features/chat/presentation/chat_controller.dart';
import '../features/chat/presentation/chat_screen.dart';
import '../features/chat/domain/chat_repository.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/wellbeing/presentation/tools_screen.dart';
import '../features/learn/presentation/learn_screen.dart';
import '../features/journal/presentation/journal_screen.dart';
import '../features/care/presentation/care_screen.dart';
import '../shared/widgets/wellness_ui.dart';
import 'app_theme.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  void _openTab(int index) => setState(() => _selectedIndex = index);
  static const destinations = [
    ('Today', Icons.grid_view_outlined, Icons.grid_view_rounded),
    ('Explore', Icons.auto_stories_outlined, Icons.auto_stories_rounded),
    ('Chat', Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded),
    ('My journal', Icons.edit_note_outlined, Icons.edit_note_rounded),
    ('Care', Icons.favorite_outline_rounded, Icons.favorite_rounded),
  ];
  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    final body = IndexedStack(
      index: _selectedIndex,
      children: [
        HomeScreen(
          onOpenChat: () => _openTab(2),
          onOpenTools: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const ToolsScreen()),
          ),
          onOpenLearn: () => _openTab(1),
          onOpenJournal: () => _openTab(3),
          onOpenCare: () => _openTab(4),
        ),
        const LearnScreen(),
        ChangeNotifierProvider(
          create: (context) => ChatController(context.read<ChatRepository>()),
          child: const ChatScreen(),
        ),
        const JournalScreen(),
        const CareScreen(),
      ],
    );
    return Scaffold(
      body: Row(
        children: [
          if (wide)
            Container(
              width: 226,
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(right: BorderSide(color: AppTheme.line)),
              ),
              child: SafeArea(
                child: LayoutBuilder(
                  builder: (context, bounds) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: bounds.maxHeight),
                      child: IntrinsicHeight(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 32,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  BrandMark(),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        'mindcare',
                                        style: TextStyle(
                                          fontSize: 25,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -1,
                                          color: AppTheme.deepForest,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              const Padding(
                                padding: EdgeInsets.only(left: 2),
                                child: Text(
                                  'Room to feel. Space to grow.',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.mutedInk,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 46),
                              const Eyebrow('Your everyday space'),
                              const SizedBox(height: 20),
                              for (var i = 0; i < destinations.length; i++)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Material(
                                    color: _selectedIndex == i
                                        ? AppTheme.mint
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(15),
                                    child: ListTile(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                      leading: Icon(
                                        _selectedIndex == i
                                            ? destinations[i].$3
                                            : destinations[i].$2,
                                        color: _selectedIndex == i
                                            ? AppTheme.forest
                                            : AppTheme.mutedInk,
                                      ),
                                      title: Text(
                                        destinations[i].$1,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: _selectedIndex == i
                                              ? FontWeight.w700
                                              : FontWeight.w400,
                                          color: _selectedIndex == i
                                              ? AppTheme.forest
                                              : AppTheme.mutedInk,
                                        ),
                                      ),
                                      onTap: () => _openTab(i),
                                    ),
                                  ),
                                ),
                              const Spacer(),
                              SurfaceCard(
                                color: AppTheme.mint,
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.spa_outlined,
                                      color: AppTheme.forest,
                                      size: 28,
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'A pause is productive, too.',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.deepForest,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    TextButton(
                                      onPressed: () => Navigator.push(
                                        context,
                                        MaterialPageRoute<void>(
                                          builder: (_) => const ToolsScreen(),
                                        ),
                                      ),
                                      child: const Text('Take a moment →'),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                              TextButton.icon(
                                onPressed: () => showProfile(context),
                                icon: const Icon(Icons.tune_rounded, size: 18),
                                label: const Text('Your space & privacy'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Expanded(child: body),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppTheme.line)),
              ),
              child: NavigationBar(
                selectedIndex: _selectedIndex,
                onDestinationSelected: _openTab,
                destinations: destinations
                    .map(
                      (d) => NavigationDestination(
                        icon: Icon(d.$2, size: 23),
                        selectedIcon: Icon(d.$3, size: 23),
                        label: d.$1,
                      ),
                    )
                    .toList(),
              ),
            ),
    );
  }
}
