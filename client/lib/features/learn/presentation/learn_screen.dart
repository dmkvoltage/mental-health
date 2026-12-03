import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_theme.dart';
import '../../../core/state/wellbeing_store.dart';
import '../../../shared/widgets/wellness_ui.dart';
import '../../../shared/widgets/awareness_collection.dart';
import '../../wellbeing/presentation/tools_screen.dart';

class WellnessLesson {
  const WellnessLesson(
    this.id,
    this.category,
    this.title,
    this.subtitle,
    this.icon,
    this.color,
    this.minutes,
    this.sections,
    this.source,
    this.url,
  );
  final String id, category, title, subtitle, source, url;
  final IconData icon;
  final Color color;
  final int minutes;
  final List<(String, String)> sections;
}

const lessons = [
  WellnessLesson(
    'stress',
    'Stress & anxiety',
    'When your mind feels too full',
    'Understand stress and make a little room to breathe.',
    Icons.psychology_outlined,
    AppTheme.mint,
    4,
    [
      (
        'Notice the signals',
        'Stress can show up in your thoughts, your sleep, your body, or the way you connect with people. Start by noticing what feels different, without judging yourself.',
      ),
      (
        'Come back to the present',
        'Feel your feet resting on the floor. Look around and name a few things you can see and hear. You can return to one small task in front of you, even while difficult feelings are present.',
      ),
      (
        'Choose one small step',
        'Try a gentle pause, a short walk, or a conversation with someone you trust. If stress is persistent or makes daily life hard, a qualified health professional can help.',
      ),
    ],
    'World Health Organization · Stress',
    'https://www.who.int/news-room/questions-and-answers/item/stress',
  ),
  WellnessLesson(
    'sleep',
    'Sleep',
    'A gentler way to end your day',
    'Build a wind-down routine that works for you.',
    Icons.nights_stay_outlined,
    AppTheme.lavender,
    3,
    [
      (
        'Give rest a regular rhythm',
        'Try getting up at a similar time each day. A predictable rhythm can help your body know when it is time to rest.',
      ),
      (
        'Create a softer landing',
        'Make room for a quiet activity before bed. Put tomorrow’s tasks on paper, lower the lights, and choose a comfortable place to rest. Avoid forcing yourself to fall asleep.',
      ),
      (
        'Get support when you need it',
        'If sleep difficulties persist, affect your daytime activities, or worry you, speak with a healthcare professional. A routine is one support, not a cure for every sleep problem.',
      ),
    ],
    'NHS · Every Mind Matters: Sleep',
    'https://www.nhs.uk/every-mind-matters/mental-health-issues/sleep/',
  ),
  WellnessLesson(
    'feelings',
    'Emotions',
    'Your feelings deserve a name',
    'A small practice in understanding yourself.',
    Icons.favorite_outline_rounded,
    AppTheme.peach,
    3,
    [
      (
        'Pause and notice',
        'You do not have to change a feeling before you acknowledge it. Notice where you feel it in your body and what thoughts come with it.',
      ),
      (
        'Name what is here',
        'Try a simple phrase: “I’m noticing worry” or “I’m feeling disappointed.” Feelings can overlap. It is okay if the right word takes time.',
      ),
      (
        'Respond with kindness',
        'Ask yourself what might help you take the next small step. You could rest, write a few lines, or talk with someone who listens. You can seek help even if you cannot explain everything yet.',
      ),
    ],
    'WHO · Doing what matters in times of stress',
    'https://www.who.int/publications/i/item/9789240003927',
  ),
  WellnessLesson(
    'connection',
    'Relationships',
    'You don’t have to carry it alone',
    'Make space for meaningful connection.',
    Icons.people_outline_rounded,
    Color(0xFFF3EBCF),
    4,
    [
      (
        'Start with someone you trust',
        'Support can begin with a friend, family member, community member, or qualified professional. Choose someone who helps you feel heard and respected.',
      ),
      (
        'Ask for what you need',
        'Try: “I’m having a hard day. Do you have a few minutes to listen?” You can say whether you want someone to listen, keep you company, or help you look for care.',
      ),
      (
        'Take care of your boundaries',
        'You can decide what to share and when. If you feel unsafe in a relationship, seek support from a trusted person or local service. Immediate danger needs urgent in-person help.',
      ),
    ],
    'WHO · Mental health: strengthening our response',
    'https://www.who.int/news-room/fact-sheets/detail/mental-health-strengthening-our-response',
  ),
  WellnessLesson(
    'confidence',
    'Self-kindness',
    'Talk to yourself like a friend',
    'Turn down the volume on your inner critic.',
    Icons.wb_sunny_outlined,
    Color(0xFFF5EBCB),
    3,
    [
      (
        'Recognize a difficult thought',
        'When you notice harsh self-talk, try naming it as a thought rather than a fact. “I’m having the thought that I’m not doing enough” creates a little room around it.',
      ),
      (
        'Try a kinder sentence',
        'Imagine what you might say to a friend in the same situation. Choose something honest and gentle: “This is hard, and I can take one step.”',
      ),
      (
        'Act on what matters',
        'Think of one value that matters to you, such as kindness or connection. Choose a small action that reflects it today. You do not need to feel perfect to begin.',
      ),
    ],
    'WHO · Doing what matters in times of stress',
    'https://www.who.int/publications/i/item/9789240003927',
  ),
  WellnessLesson(
    'care',
    'Getting support',
    'What happens when you ask for help?',
    'A clearer first step toward professional support.',
    Icons.health_and_safety_outlined,
    Color(0xFFE4EFF2),
    4,
    [
      (
        'You can start with a conversation',
        'A primary care clinician can be a first point of contact. You can describe what has been happening, how long it has lasted, and how it affects daily life.',
      ),
      (
        'Prepare a few notes',
        'Write down changes in sleep, mood, appetite, concentration, or energy, and any questions you have. You can bring a trusted person if you want support.',
      ),
      (
        'Your needs matter',
        'Ask about the clinician’s qualifications, confidentiality, costs, and available options. Care should respect your preferences and circumstances. Seek urgent in-person help if you are in immediate danger.',
      ),
    ],
    'WHO · Mental health: strengthening our response',
    'https://www.who.int/news-room/fact-sheets/detail/mental-health-strengthening-our-response',
  ),
];

void openLesson(BuildContext context, WellnessLesson lesson) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => LessonScreen(lesson: lesson)));

class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});
  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  String _category = 'All';
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final store = context.watch<WellbeingStore>();
    final filtered = lessons
        .where(
          (l) =>
              (_category == 'All' ||
                  (_category == 'Saved'
                      ? store.savedLessons.contains(l.id)
                      : l.category == _category)) &&
              '${l.title} ${l.category} ${l.subtitle}'.toLowerCase().contains(
                _query.toLowerCase(),
              ),
        )
        .toList();
    return WellnessPage(
      children: [
        const PageIntro(
          eyebrow: 'Explore & grow',
          title: 'A little understanding.\nA little more ease.',
          description:
              'Practical knowledge and gentle tools for everyday life.',
        ),
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: const InputDecoration(
            hintText: 'Search stress, sleep, emotions…',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 20),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['All', 'Saved', ...lessons.map((l) => l.category)]
                .map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c),
                      selected: c == _category,
                      onSelected: (_) => setState(() => _category = c),
                      selectedColor: AppTheme.lime,
                      showCheckmark: false,
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 26),
        SurfaceCard(
          color: AppTheme.mint,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const ToolsScreen()),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.self_improvement_rounded,
                color: AppTheme.forest,
                size: 42,
              ),
              SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow('Your wellbeing toolkit', color: AppTheme.forest),
                    SizedBox(height: 8),
                    Text(
                      'Less scrolling. More grounding.',
                      style: TextStyle(
                        color: AppTheme.ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Breathing, grounding & mindful pauses',
                      style: TextStyle(color: AppTheme.mutedInk),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_rounded, color: AppTheme.forest),
            ],
          ),
        ),
        const SizedBox(height: 30),
        SectionTitle(
          _category == 'Saved' ? 'Your saved reads' : 'For a healthier mind',
          eyebrow: 'A few minutes for you',
        ),
        if (filtered.isEmpty)
          const SurfaceCard(
            child: Column(
              children: [
                Icon(
                  Icons.auto_stories_outlined,
                  size: 40,
                  color: AppTheme.forest,
                ),
                SizedBox(height: 12),
                Text('No reads here yet'),
                SizedBox(height: 6),
                Text(
                  'Try another search, or bookmark a lesson you’d like to return to.',
                ),
              ],
            ),
          ),
        LayoutBuilder(
          builder: (context, bounds) {
            final columns = bounds.maxWidth > 720
                ? 3
                : bounds.maxWidth > 480
                ? 2
                : 1;
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: filtered
                  .map(
                    (lesson) => SizedBox(
                      width: (bounds.maxWidth - (columns - 1) * 16) / columns,
                      child: LessonCard(lesson: lesson),
                    ),
                  )
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 28),
        const AwarenessCollection(),
        const SizedBox(height: 24),
        const Text(
          'Educational content, adapted in original words from the sources linked in each lesson. It does not diagnose or replace care.',
          style: TextStyle(color: AppTheme.mutedInk, fontSize: 12, height: 1.5),
        ),
      ],
    );
  }
}

class LessonCard extends StatelessWidget {
  const LessonCard({required this.lesson, super.key});
  final WellnessLesson lesson;
  @override
  Widget build(BuildContext context) => SurfaceCard(
    onTap: () => openLesson(context, lesson),
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 132,
          width: double.infinity,
          color: lesson.color,
          child: ['feelings', 'connection', 'confidence'].contains(lesson.id)
              ? Image.asset(
                  WellnessImages.people,
                  fit: BoxFit.cover,
                  semanticLabel:
                      'A diverse collection of minds and experiences',
                )
              : Stack(
                  children: [
                    Positioned(
                      right: -15,
                      top: -30,
                      child: Icon(
                        Icons.circle_outlined,
                        size: 180,
                        color: AppTheme.forest.withValues(alpha: .08),
                      ),
                    ),
                    Center(
                      child: Icon(
                        lesson.icon,
                        size: 64,
                        color: AppTheme.deepForest,
                      ),
                    ),
                    Positioned(
                      left: 16,
                      bottom: 12,
                      child: Text(
                        '${lesson.minutes} MIN READ',
                        style: const TextStyle(
                          fontSize: 9,
                          letterSpacing: 1.2,
                          color: AppTheme.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Eyebrow(lesson.category),
              const SizedBox(height: 10),
              Text(
                lesson.title,
                style: const TextStyle(
                  fontSize: 19,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(lesson.subtitle),
              const SizedBox(height: 16),
              const Row(
                children: [
                  Text(
                    'Read story',
                    style: TextStyle(
                      color: AppTheme.forest,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Spacer(),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: AppTheme.forest,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class LessonScreen extends StatelessWidget {
  const LessonScreen({required this.lesson, super.key});
  final WellnessLesson lesson;
  @override
  Widget build(BuildContext context) {
    final store = context.watch<WellbeingStore>();
    final saved = store.savedLessons.contains(lesson.id);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mindful reading'),
        actions: [
          IconButton(
            tooltip: saved ? 'Remove bookmark' : 'Save lesson',
            onPressed: () => store.toggleLesson(lesson.id),
            icon: Icon(
              saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            ),
          ),
        ],
      ),
      body: WellnessPage(
        children: [
          SurfaceCard(
            color: lesson.color,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(lesson.icon, size: 56, color: AppTheme.forest),
                const SizedBox(height: 24),
                Eyebrow('${lesson.category} · ${lesson.minutes} min read'),
                const SizedBox(height: 12),
                Text(
                  lesson.title,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  lesson.subtitle,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          for (final section in lesson.sections) ...[
            Text(section.$1, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Text(
              section.$2,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(height: 1.8),
            ),
            const SizedBox(height: 28),
          ],
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Eyebrow('Keep learning'),
                const SizedBox(height: 10),
                Text(lesson.source),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => openResource(context, lesson.url),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('Read the original resource'),
                ),
              ],
            ),
          ),
          if (store.storageError != null) Text(store.storageError!),
        ],
      ),
    );
  }
}
