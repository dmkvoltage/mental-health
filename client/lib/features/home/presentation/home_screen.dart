import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.onOpenChat,
    required this.onOpenTools,
    super.key,
  });

  final VoidCallback onOpenChat;
  final VoidCallback onOpenTools;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _selectedMood;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
                sliver: SliverList.list(
                  children: [
                    const _HomeHeader(),
                    const SizedBox(height: 25),
                    _WelcomeCard(onOpenChat: widget.onOpenChat),
                    const SizedBox(height: 28),
                    _SectionHeading(
                      title: 'Check in with yourself',
                      subtitle:
                          'No scores, no pressure. Just notice what is here.',
                    ),
                    const SizedBox(height: 14),
                    _MoodCheckIn(
                      selectedMood: _selectedMood,
                      onSelected: (mood) {
                        setState(() => _selectedMood = mood);
                      },
                    ),
                    const SizedBox(height: 28),
                    _SectionHeading(
                      title: 'Support for this moment',
                      subtitle: 'Small, gentle ways to care for yourself.',
                      actionLabel: 'Explore',
                      onAction: widget.onOpenTools,
                    ),
                    const SizedBox(height: 14),
                    _BreathingCard(onTap: widget.onOpenTools),
                    const SizedBox(height: 12),
                    _GroundingCard(onTap: widget.onOpenTools),
                    const SizedBox(height: 22),
                    const _UrgentSupportCard(),
                    const SizedBox(height: 18),
                    const _CareNote(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.forest, AppTheme.deepForest],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(17),
          ),
          child: const Icon(Icons.spa_rounded, color: Colors.white, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('MindCare', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 1),
              Text(
                'A little care for your mind',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.mutedInk,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: AppTheme.line),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.favorite_border_rounded,
                color: AppTheme.forest,
                size: 14,
              ),
              SizedBox(width: 5),
              Text(
                'At your pace',
                style: TextStyle(
                  color: AppTheme.deepForest,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({required this.onOpenChat});

  final VoidCallback onOpenChat;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(23, 24, 23, 23),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.deepForest, AppTheme.forest, Color(0xFF6D9180)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: AppTheme.deepForest.withValues(alpha: 0.16),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          const Positioned(
            right: -28,
            top: -29,
            child: CircleAvatar(
              radius: 72,
              backgroundColor: Color(0x16FFFFFF),
              child: CircleAvatar(
                radius: 48,
                backgroundColor: Color(0x12FFFFFF),
                child: Icon(
                  Icons.spa_rounded,
                  size: 48,
                  color: Color(0x55FFFFFF),
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text(
                  'MENTAL WELLBEING · AT YOUR PACE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'A little space for\nhow you feel.',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontSize: 31,
                  height: 1.08,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Talk things through, take a breath, or simply pause. Start wherever you are.',
                style: TextStyle(
                  color: Color(0xFFE7F0EB),
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 21),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    onPressed: onOpenChat,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTheme.deepForest,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 17,
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 19,
                    ),
                    label: const Text('Start a conversation'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onOpenChat,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0x66FFFFFF)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.mic_none_rounded, size: 19),
                    label: const Text('Talk it out'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ],
          ),
        ),
        if (actionLabel != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    );
  }
}

class _MoodCheckIn extends StatelessWidget {
  const _MoodCheckIn({required this.selectedMood, required this.onSelected});

  final String? selectedMood;
  final ValueChanged<String> onSelected;

  static const moods = [
    ('Low', Icons.sentiment_very_dissatisfied_outlined),
    ('Okay', Icons.sentiment_neutral_outlined),
    ('A little better', Icons.sentiment_satisfied_outlined),
    ('Good', Icons.sentiment_very_satisfied_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.line),
        boxShadow: [
          BoxShadow(
            color: AppTheme.deepForest.withValues(alpha: 0.035),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How are you feeling right now?',
            style: TextStyle(
              color: AppTheme.ink,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: moods.map((mood) {
              final isSelected = selectedMood == mood.$1;
              return ChoiceChip(
                avatar: Icon(
                  mood.$2,
                  size: 19,
                  color: isSelected ? Colors.white : AppTheme.forest,
                ),
                label: Text(mood.$1),
                selected: isSelected,
                onSelected: (_) => onSelected(mood.$1),
                selectedColor: AppTheme.forest,
                backgroundColor: AppTheme.paper,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : AppTheme.ink,
                  fontWeight: FontWeight.w600,
                ),
                side: BorderSide(
                  color: isSelected ? AppTheme.forest : AppTheme.line,
                ),
              );
            }).toList(),
          ),
          if (selectedMood != null) ...[
            const SizedBox(height: 12),
            Text(
              'Thanks for checking in. There is no right or wrong way to feel.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ],
      ),
    );
  }
}

class _BreathingCard extends StatelessWidget {
  const _BreathingCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.mint,
      borderRadius: BorderRadius.circular(23),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Row(
            children: [
              Container(
                width: 55,
                height: 55,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.air_rounded,
                  color: AppTheme.forest,
                  size: 29,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'One-minute breathing space',
                      style: TextStyle(
                        color: AppTheme.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Ease into a slower, steady rhythm.',
                      style: TextStyle(
                        color: AppTheme.mutedInk,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroundingCard extends StatelessWidget {
  const _GroundingCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.lavender,
      borderRadius: BorderRadius.circular(23),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(23),
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Row(
            children: [
              Container(
                width: 55,
                height: 55,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.center_focus_strong_rounded,
                  color: Color(0xFF655D8B),
                  size: 27,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ground yourself',
                      style: TextStyle(
                        color: AppTheme.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Reconnect with the present, one sense at a time.',
                      style: TextStyle(
                        color: AppTheme.mutedInk,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_rounded, color: AppTheme.ink),
            ],
          ),
        ),
      ),
    );
  }
}

class _UrgentSupportCard extends StatelessWidget {
  const _UrgentSupportCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppTheme.peach,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF0D8C9)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.health_and_safety_outlined,
            color: Color(0xFF8A503E),
            size: 22,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Need urgent support?',
                  style: TextStyle(
                    color: Color(0xFF633B30),
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'If you may be in immediate danger, contact local emergency '
                  'services or someone you trust. MindCare is not an emergency service.',
                  style: TextStyle(
                    color: Color(0xFF704B40),
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CareNote extends StatelessWidget {
  const _CareNote();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, size: 18, color: AppTheme.mutedInk),
        SizedBox(width: 9),
        Expanded(
          child: Text(
            'MindCare offers supportive conversation and general wellbeing '
            'information. It does not diagnose or replace professional care.',
            style: TextStyle(
              color: AppTheme.mutedInk,
              fontSize: 12,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}
