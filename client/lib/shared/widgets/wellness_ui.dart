import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/app_theme.dart';
import '../branding/brain_mark.dart';

const moodNames = ['Struggling', 'Low', 'Okay', 'Good', 'Great'];
const moodIcons = [
  Icons.sentiment_very_dissatisfied_rounded,
  Icons.sentiment_dissatisfied_rounded,
  Icons.sentiment_neutral_rounded,
  Icons.sentiment_satisfied_alt_rounded,
  Icons.sentiment_very_satisfied_rounded,
];
const moodColors = [
  Color(0xFFEAE4F3),
  Color(0xFFE4EAF7),
  Color(0xFFFFEAC3),
  Color(0xFFE5F0D4),
  Color(0xFFCDEBD8),
];

Future<void> openResource(BuildContext context, String url) async {
  try {
    if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) {
      return;
    }
  } catch (_) {
    /* Show a useful retry message below. */
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Could not open the link. Visit $url in your browser.'),
      ),
    );
  }
}

class WellnessPage extends StatelessWidget {
  const WellnessPage({required this.children, super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: ListView(
          padding: EdgeInsets.symmetric(
            horizontal: MediaQuery.sizeOf(context).width < 600 ? 22 : 36,
            vertical: 24,
          ),
          children: children,
        ),
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.title, {
    this.eyebrow,
    this.action,
    this.onAction,
    super.key,
  });
  final String title;
  final String? eyebrow;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null) ...[
                Eyebrow(eyebrow!),
                const SizedBox(height: 6),
              ],
              Text(title, style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(action!),
                const SizedBox(width: 5),
                const Icon(Icons.arrow_forward_rounded, size: 16),
              ],
            ),
          ),
      ],
    ),
  );
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {this.color = AppTheme.forest, super.key});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(
      color: color,
      fontSize: 10,
      letterSpacing: 1.8,
      fontWeight: FontWeight.w700,
    ),
  );
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(22),
    this.onTap,
    super.key,
  });
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: color,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(26),
      side: BorderSide(color: AppTheme.line.withValues(alpha: .65)),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class BrandMark extends StatelessWidget {
  const BrandMark({this.size = 42, super.key});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: AppTheme.mint,
      borderRadius: BorderRadius.circular(size * .35),
    ),
    child: Padding(
      padding: EdgeInsets.all(size * .04),
      child: BrainMark(size: size * .92),
    ),
  );
}

class WellnessArt extends StatelessWidget {
  const WellnessArt({
    this.fit = BoxFit.cover,
    this.height,
    this.asset = 'assets/images/mindcare-garden.webp',
    super.key,
  });
  final BoxFit fit;
  final String asset;
  final double? height;
  @override
  Widget build(BuildContext context) => Image.asset(
    asset,
    height: height,
    width: double.infinity,
    fit: fit,
    errorBuilder: (_, error, stack) => Container(
      height: height ?? 220,
      color: AppTheme.mint,
      child: const Icon(
        Icons.self_improvement_rounded,
        color: AppTheme.forest,
        size: 110,
      ),
    ),
  );
}

class MoodPicker extends StatelessWidget {
  const MoodPicker({
    required this.selected,
    required this.onChanged,
    super.key,
  });
  final int? selected;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: List.generate(
      5,
      (i) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Semantics(
            selected: selected == i,
            button: true,
            label: 'Feeling ${moodNames[i]}',
            child: InkWell(
              onTap: () => onChanged(i),
              borderRadius: BorderRadius.circular(18),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      width: 48,
                      height: 52,
                      decoration: BoxDecoration(
                        color: moodColors[i],
                        borderRadius: BorderRadius.circular(19),
                        border: Border.all(
                          color: selected == i
                              ? AppTheme.forest
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Icon(moodIcons[i], size: 30, color: AppTheme.ink),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      moodNames[i],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: selected == i
                            ? AppTheme.forest
                            : AppTheme.mutedInk,
                        fontWeight: selected == i
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class PageIntro extends StatelessWidget {
  const PageIntro({
    required this.eyebrow,
    required this.title,
    required this.description,
    this.trailing,
    super.key,
  });
  final String eyebrow, title, description;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(child: Eyebrow(eyebrow)),
          ?trailing,
        ],
      ),
      const SizedBox(height: 12),
      Text(title, style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 10),
      Text(
        description,
        style: Theme.of(
          context,
        ).textTheme.bodyLarge?.copyWith(color: AppTheme.mutedInk),
      ),
      const SizedBox(height: 28),
    ],
  );
}
