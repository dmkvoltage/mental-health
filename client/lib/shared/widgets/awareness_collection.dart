import 'package:flutter/material.dart';
import '../../app/app_theme.dart';
import '../../features/learn/presentation/learn_screen.dart';
import 'wellness_ui.dart';

abstract final class WellnessImages {
  static const people =
      'assets/images/may-is-mental-health-awareness-month-diversity-silhouettes-of-adults-and-children-of-different-nationalities-and-appearances-colorful-people-contour-in-flat-style-vector-2.jpg';
  static const awareness =
      'assets/images/may-is-mental-health-awareness-month-diversity-silhouettes-of-adults-and-children-of-different-nationalities-and-appearances-colorful-people-contour-in-flat-style-vector.jpg';
  static const minds =
      'assets/images/banner-for-mental-health-awareness-month-in-may.jpg';
  static const together =
      'assets/images/Panromic_May_Is_Mental_HEALTH_Awareness_Month_image.png';
  static const ribbon =
      'assets/images/medical-health-care-health-awareness-month-may.jpg';
}

class AwarenessCollection extends StatelessWidget {
  const AwarenessCollection({super.key});
  @override
  Widget build(BuildContext context) {
    const stories = [
      (
        WellnessImages.awareness,
        'Every mind belongs.',
        'Understanding your emotions',
        2,
      ),
      (
        WellnessImages.minds,
        'Care starts with understanding.',
        'Make a little room for your mind',
        0,
      ),
      (
        WellnessImages.together,
        'Different stories. Shared humanity.',
        'Connection, at your pace',
        3,
      ),
      (
        WellnessImages.ribbon,
        'Let’s make care a conversation.',
        'Your first step toward support',
        5,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle(
          'A little perspective',
          eyebrow: 'Mental health awareness',
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: 16),
          child: Text(
            'Illustrated stories from our awareness collection. Care matters all year.',
          ),
        ),
        SizedBox(
          height: 250,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: stories.length,
            separatorBuilder: (_, index) => const SizedBox(width: 14),
            itemBuilder: (context, i) {
              final story = stories[i];
              return SizedBox(
                width: MediaQuery.sizeOf(context).width < 400 ? 270 : 310,
                child: SurfaceCard(
                  padding: EdgeInsets.zero,
                  onTap: () => openLesson(context, lessons[story.$4]),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        color: Colors.white,
                        height: 108,
                        width: double.infinity,
                        alignment: Alignment.center,
                        child: Image.asset(
                          story.$1,
                          fit: BoxFit.contain,
                          semanticLabel: 'Mental health awareness illustration',
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                story.$2,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.ink,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                story.$3,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.mutedInk,
                                ),
                              ),
                              const Spacer(),
                              const Row(
                                children: [
                                  Text(
                                    'Explore the story',
                                    style: TextStyle(
                                      color: AppTheme.leaf,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Spacer(),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 17,
                                    color: AppTheme.leaf,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
