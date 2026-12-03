import 'package:flutter/material.dart';
import '../../app/app_theme.dart';

class WellnessNavigation extends StatelessWidget {
  const WellnessNavigation({
    required this.selectedIndex,
    required this.onSelected,
    required this.onTools,
    super.key,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback onTools;
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SizedBox(
      height: 108,
      child: Stack(
        children: [
          Positioned.fill(
            top: 22,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppTheme.paper,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.deepForest.withValues(alpha: .06),
                    blurRadius: 22,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _destination('Today', Icons.home_outlined, Icons.home_rounded, 0),
              _destination(
                'Explore',
                Icons.auto_stories_outlined,
                Icons.auto_stories_rounded,
                1,
              ),
              Expanded(
                child: Column(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.green.withValues(alpha: .3),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: SizedBox(
                        width: 60,
                        height: 60,
                        child: IconButton.filled(
                          tooltip: 'Open quick tools',
                          onPressed: onTools,
                          style: IconButton.styleFrom(
                            backgroundColor: AppTheme.green,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.zero,
                          ),
                          icon: const _ToolsGlyph(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'Tools',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppTheme.leaf,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              _destination(
                'My journal',
                Icons.edit_note_outlined,
                Icons.edit_note_rounded,
                3,
              ),
              _destination(
                'Care',
                Icons.people_outline_rounded,
                Icons.people_rounded,
                4,
              ),
            ],
          ),
        ],
      ),
    ),
  );
  Widget _destination(
    String label,
    IconData icon,
    IconData selectedIcon,
    int index,
  ) {
    final selected = selectedIndex == index;
    return Expanded(
      child: Semantics(
        selected: selected,
        child: InkWell(
          onTap: () => onSelected(index),
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.only(top: 18, bottom: 15),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected ? selectedIcon : icon,
                  color: selected ? AppTheme.green : const Color(0xFF969C96),
                  size: 29,
                ),
                const SizedBox(height: 7),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? AppTheme.leaf : AppTheme.mutedInk,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolsGlyph extends StatelessWidget {
  const _ToolsGlyph();
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 25,
    height: 25,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(
        2,
        (_) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            2,
            (_) => Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.8),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
