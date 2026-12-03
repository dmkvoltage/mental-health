import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_theme.dart';
import '../../../core/state/wellbeing_store.dart';
import '../../../shared/widgets/wellness_ui.dart';

Future<void> openCheckIn(BuildContext context, {int? mood, String? prompt}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.paper,
      builder: (_) => CheckInSheet(initialMood: mood, prompt: prompt),
    );

class CheckInSheet extends StatefulWidget {
  const CheckInSheet({this.initialMood, this.prompt, super.key});
  final int? initialMood;
  final String? prompt;
  @override
  State<CheckInSheet> createState() => _CheckInSheetState();
}

class _CheckInSheetState extends State<CheckInSheet> {
  late int? _mood = widget.initialMood;
  final _note = TextEditingController();
  bool _saving = false;
  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_mood == null) {
      return;
    }
    setState(() => _saving = true);
    final saved = await context.read<WellbeingStore>().saveEntry(
      _mood!,
      _note.text,
    );
    if (!mounted) {
      return;
    }
    if (saved) {
      Navigator.pop(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('A moment for you, saved.')));
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      22,
      16,
      22,
      MediaQuery.viewInsetsOf(context).bottom + 28,
    ),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(child: Eyebrow('A moment to check in')),
                IconButton(
                  tooltip: 'Close check-in',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              'How are you, really?',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text('All feelings are welcome here.'),
            const SizedBox(height: 18),
            MoodPicker(
              selected: _mood,
              onChanged: (v) => setState(() => _mood = v),
            ),
            const SizedBox(height: 24),
            Text(
              widget.prompt ?? 'What’s on your mind?',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              minLines: 3,
              maxLines: 6,
              maxLength: 3000,
              decoration: const InputDecoration(
                hintText:
                    'Write a little, or leave it here. This part is optional.',
              ),
            ),
            const SizedBox(height: 12),
            const Row(
              children: [
                Icon(
                  Icons.phone_android_rounded,
                  size: 15,
                  color: AppTheme.mutedInk,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Saved on this device. Not sent to the AI chat.',
                    style: TextStyle(fontSize: 12, color: AppTheme.mutedInk),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (context.watch<WellbeingStore>().storageError != null)
              Text(context.read<WellbeingStore>().storageError!),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _mood == null || _saving ? null : _save,
                child: Text(_saving ? 'Saving…' : 'Save my check-in'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class JournalScreen extends StatelessWidget {
  const JournalScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final store = context.watch<WellbeingStore>();
    final now = DateTime.now();
    final days = List.generate(
      7,
      (i) => DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: 6 - i)),
    );
    return WellnessPage(
      children: [
        const PageIntro(
          eyebrow: 'Your personal journal',
          title: 'Every feeling\nhas a place here.',
          description:
              'Check in, put thoughts into words, and notice your own patterns.',
        ),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle(
                'Your week in feelings',
                eyebrow: 'A little self-awareness',
              ),
              Row(
                children: days.map((day) {
                  final entries = store.entries.where(
                    (e) =>
                        e.date.year == day.year &&
                        e.date.month == day.month &&
                        e.date.day == day.day,
                  );
                  final mood = entries.isEmpty ? null : entries.first.mood;
                  const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                  return Expanded(
                    child: Column(
                      children: [
                        Text(
                          names[day.weekday - 1],
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.mutedInk,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Semantics(
                          label:
                              '${day.day}/${day.month}: ${mood == null ? 'No check-in' : moodNames[mood]}',
                          child: Container(
                            width: 33,
                            height: 42,
                            decoration: BoxDecoration(
                              color: mood == null
                                  ? AppTheme.paper
                                  : moodColors[mood],
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              mood == null
                                  ? Icons.remove_rounded
                                  : moodIcons[mood],
                              size: 24,
                              color: mood == null
                                  ? AppTheme.line
                                  : AppTheme.ink,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${day.day}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppTheme.mutedInk,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              const Text(
                'No perfect streaks needed. Return whenever you like.',
                style: TextStyle(fontSize: 12, color: AppTheme.mutedInk),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        FilledButton.icon(
          onPressed: () => openCheckIn(context),
          icon: const Icon(Icons.edit_note_rounded),
          label: const Text('Write a reflection'),
        ),
        const SizedBox(height: 30),
        const SectionTitle(
          'A small place to start',
          eyebrow: 'Journal prompts',
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children:
              [
                    'What do I need today?',
                    'One thing I’m grateful for…',
                    'What can I let go of?',
                  ]
                  .map(
                    (prompt) => ActionChip(
                      label: Text(prompt),
                      avatar: const Icon(Icons.auto_awesome_outlined, size: 16),
                      onPressed: () => openCheckIn(context, prompt: prompt),
                    ),
                  )
                  .toList(),
        ),
        const SizedBox(height: 30),
        SectionTitle(
          'Your reflections',
          eyebrow: '${store.entries.length} moments recorded',
        ),
        if (store.entries.isEmpty)
          const SurfaceCard(
            color: AppTheme.mint,
            child: Column(
              children: [
                Icon(Icons.menu_book_rounded, color: AppTheme.forest, size: 44),
                SizedBox(height: 14),
                Text(
                  'The first page is yours.',
                  style: TextStyle(
                    fontSize: 20,
                    color: AppTheme.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'A feeling, a sentence, a small win. There’s no wrong way to begin.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        for (final entry in store.entries) ...[
          SurfaceCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: moodColors[entry.mood],
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Icon(moodIcons[entry.mood], color: AppTheme.ink),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        moodNames[entry.mood],
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${entry.date.day}/${entry.date.month}/${entry.date.year} · ${entry.date.hour.toString().padLeft(2, '0')}:${entry.date.minute.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.mutedInk,
                        ),
                      ),
                      if (entry.note.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          entry.note,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Delete reflection',
                  onPressed: () async {
                    final delete = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Delete this reflection?'),
                        content: const Text(
                          'This will remove it from this device.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Keep it'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    );
                    if (delete == true) {
                      await store.deleteEntry(entry.id);
                    }
                  },
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    color: AppTheme.mutedInk,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (store.storageError != null) Text(store.storageError!),
        const SizedBox(height: 14),
        const Text(
          'Reflections use local app storage, which is not encrypted by MindCare. Use a trusted device. Clearing browser or app data may erase them.',
          style: TextStyle(fontSize: 12, height: 1.5, color: AppTheme.mutedInk),
        ),
      ],
    );
  }
}
