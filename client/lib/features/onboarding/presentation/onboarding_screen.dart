import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_theme.dart';
import '../../../core/state/wellbeing_store.dart';
import '../../../shared/widgets/wellness_ui.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;
  final _name = TextEditingController();
  final _goals = <String>{'Feel calmer'};
  bool _saving = false;
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_step < 2) {
      setState(() => _step++);
      return;
    }
    setState(() => _saving = true);
    await context.read<WellbeingStore>().completeOnboarding(
      _name.text,
      _goals.toList(),
    );
    if (mounted) {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<WellbeingStore>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1050),
            child: LayoutBuilder(
              builder: (context, bounds) {
                final wide = bounds.maxWidth > 760;
                final art = ClipRRect(
                  borderRadius: BorderRadius.circular(36),
                  child: const WellnessArt(),
                );
                final content = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const BrandMark(),
                        const SizedBox(width: 12),
                        Text(
                          'mindcare',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const Spacer(),
                        if (_step > 0)
                          IconButton(
                            tooltip: 'Previous step',
                            onPressed: () => setState(() => _step--),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    Row(
                      children: List.generate(
                        3,
                        (i) => AnimatedContainer(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 250),
                          margin: const EdgeInsets.only(right: 6),
                          width: i == _step ? 32 : 9,
                          height: 6,
                          decoration: BoxDecoration(
                            color: i == _step ? AppTheme.forest : AppTheme.line,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    Eyebrow(
                      [
                        'A little care. Every day.',
                        'Your journey, your pace',
                        'Make yourself at home',
                      ][_step],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      [
                        'A softer space\nfor your mind.',
                        'What would you like\nmore of?',
                        'Let’s make this\nspace yours.',
                      ][_step],
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontSize: wide ? 48 : 36, height: 1.12),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      [
                        'Understand your feelings, build small rituals, and find support. You don’t have to figure it all out today.',
                        'Choose what feels right. We’ll bring the most relevant practices a little closer.',
                        'What should we call you? A first name or nickname is enough. You can also leave this blank.',
                      ][_step],
                      style: Theme.of(
                        context,
                      ).textTheme.bodyLarge?.copyWith(color: AppTheme.mutedInk),
                    ),
                    const SizedBox(height: 24),
                    if (_step == 0)
                      const Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Chip(
                            avatar: Icon(Icons.favorite_outline, size: 16),
                            label: Text('Daily check-ins'),
                          ),
                          Chip(
                            avatar: Icon(Icons.spa_outlined, size: 16),
                            label: Text('Mindful moments'),
                          ),
                          Chip(
                            avatar: Icon(Icons.chat_bubble_outline, size: 16),
                            label: Text('A listening space'),
                          ),
                        ],
                      ),
                    if (_step == 1)
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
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
                                    selected: _goals.contains(goal),
                                    onSelected: (selected) => setState(() {
                                      selected
                                          ? _goals.add(goal)
                                          : _goals.remove(goal);
                                    }),
                                    selectedColor: AppTheme.lime,
                                    padding: const EdgeInsets.all(10),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                )
                                .toList(),
                      ),
                    if (_step == 2) ...[
                      TextField(
                        controller: _name,
                        maxLength: 40,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Your name (optional)',
                          hintText: 'A name that feels like you',
                        ),
                        onSubmitted: (_) => _continue(),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Your reflections stay on this device in local app storage. Anyone with access to this browser or device may be able to read them. AI chat is sent to the server and its AI provider.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.6,
                          color: AppTheme.mutedInk,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    if (store.storageError != null)
                      Text(
                        store.storageError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _saving ? null : _continue,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _saving
                                    ? 'Saving…'
                                    : [
                                        'Let’s get started',
                                        'Continue',
                                        'Enter my space',
                                      ][_step],
                              ),
                              const SizedBox(width: 14),
                              const Icon(Icons.arrow_forward_rounded, size: 19),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_step < 2)
                      Center(
                        child: TextButton(
                          onPressed: () => setState(() => _step = 2),
                          child: const Text('I’ll explore on my own'),
                        ),
                      ),
                    const SizedBox(height: 12),
                    const Center(
                      child: Text(
                        'Small steps count. So do you.',
                        style: TextStyle(
                          color: AppTheme.mutedInk,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                );
                return SingleChildScrollView(
                  padding: EdgeInsets.all(wide ? 36 : 24),
                  child: wide
                      ? Row(
                          children: [
                            Expanded(child: SizedBox(height: 610, child: art)),
                            const SizedBox(width: 54),
                            Expanded(child: content),
                          ],
                        )
                      : Column(
                          children: [
                            SizedBox(height: 225, child: art),
                            const SizedBox(height: 26),
                            content,
                          ],
                        ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
