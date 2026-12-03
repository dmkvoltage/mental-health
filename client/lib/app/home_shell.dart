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
import '../shared/widgets/app_header.dart';
import '../shared/widgets/wellness_navigation.dart';
import '../features/wellbeing/presentation/breathing_screen.dart';
import '../features/wellbeing/presentation/grounding_screen.dart';
import '../features/calendar/presentation/awareness_calendar_screen.dart';
import 'app_theme.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  void _openTab(int index) {
    if (index != _selectedIndex) FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _selectedIndex = index);
  }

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
    final chatActive = _selectedIndex == 2;
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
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
          child: ChatScreen(embedded: true, onBack: () => _openTab(0)),
        ),
        const JournalScreen(),
        const CareScreen(),
      ],
    );
    return PopScope(
      canPop: !chatActive,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && chatActive) _openTab(0);
      },
      child: Scaffold(
        // The shell owns keyboard resizing for all embedded tab screens.
        resizeToAvoidBottomInset: true,
        body: Row(
          children: [
            if (wide && !chatActive)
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
                        constraints: BoxConstraints(
                          minHeight: bounds.maxHeight,
                        ),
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
                                            fontWeight: FontWeight.w800,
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
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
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
                                                ? FontWeight.w800
                                                : FontWeight.w700,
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                  icon: const Icon(
                                    Icons.tune_rounded,
                                    size: 18,
                                  ),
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
            Expanded(
              child: Column(
                children: [
                  if (!keyboardVisible && !chatActive)
                    AppHeader(onOpenChat: () => _openTab(2)),
                  Expanded(
                    child: MediaQuery.removePadding(
                      context: context,
                      // The chat app bar owns the status-bar inset once the
                      // shared header is hidden for the keyboard.
                      removeTop: !keyboardVisible && !chatActive,
                      child: body,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: wide || keyboardVisible || chatActive
            ? null
            : WellnessNavigation(
                selectedIndex: _selectedIndex,
                onSelected: _openTab,
                onTools: _showQuickTools,
              ),
      ),
    );
  }

  void _showQuickTools() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.paper,
      builder: (sheetContext) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.line,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  const Expanded(child: Eyebrow('A little care, within reach')),
                  IconButton(
                    tooltip: 'Close quick tools',
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              Text(
                'What would help right now?',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text('Choose one small step. We’ll meet you there.'),
              const SizedBox(height: 22),
              SurfaceCard(
                color: AppTheme.mint,
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const AwarenessCalendarScreen(),
                    ),
                  );
                },
                child: const Row(
                  children: [
                    Icon(
                      Icons.calendar_month_outlined,
                      color: AppTheme.forest,
                      size: 28,
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Awareness calendar',
                        style: TextStyle(
                          color: AppTheme.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_rounded,
                      color: AppTheme.forest,
                      size: 18,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, bounds) {
                  final columns = bounds.maxWidth > 500 ? 3 : 2;
                  final options = [
                    (
                      'Talk it through',
                      Icons.chat_bubble_outline_rounded,
                      AppTheme.mint,
                      () => _openTab(2),
                    ),
                    (
                      'Take a breath',
                      Icons.air_rounded,
                      AppTheme.lavender,
                      () => Navigator.push(
                        this.context,
                        MaterialPageRoute<void>(
                          builder: (_) => const BreathingScreen(),
                        ),
                      ),
                    ),
                    (
                      'Find grounding',
                      Icons.spa_outlined,
                      AppTheme.peach,
                      () => Navigator.push(
                        this.context,
                        MaterialPageRoute<void>(
                          builder: (_) => const GroundingScreen(),
                        ),
                      ),
                    ),
                    (
                      'Write a little',
                      Icons.edit_note_rounded,
                      const Color(0xFFF3EBCF),
                      () => _openTab(3),
                    ),
                    (
                      'Learn something',
                      Icons.auto_stories_outlined,
                      AppTheme.mint,
                      () => _openTab(1),
                    ),
                    (
                      'Find support',
                      Icons.favorite_outline_rounded,
                      AppTheme.lavender,
                      () => _openTab(4),
                    ),
                  ];
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: options
                        .map(
                          (option) => SizedBox(
                            width:
                                (bounds.maxWidth - 12 * (columns - 1)) /
                                columns,
                            child: SurfaceCard(
                              color: option.$3,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 22,
                              ),
                              onTap: () {
                                Navigator.pop(sheetContext);
                                option.$4();
                              },
                              child: Column(
                                children: [
                                  Icon(
                                    option.$2,
                                    size: 30,
                                    color: AppTheme.leaf,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    option.$1,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: AppTheme.ink,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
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
            ],
          ),
        ),
      ),
    );
  }
}
