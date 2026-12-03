import 'package:flutter/material.dart';
import '../../app/app_theme.dart';
import 'brain_mark.dart';

/// MindCare's brain mark with a conversation badge for Mira.
class MiraMark extends StatelessWidget {
  const MiraMark({this.size = 44, super.key});
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Mira, MindCare AI companion',
    image: true,
    child: SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            padding: EdgeInsets.all(size * .07),
            decoration: BoxDecoration(
              color: AppTheme.mint,
              border: Border.all(color: AppTheme.green.withValues(alpha: .22)),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(size * .34),
                topRight: Radius.circular(size * .34),
                bottomRight: Radius.circular(size * .34),
                bottomLeft: Radius.circular(size * .12),
              ),
            ),
            child: BrainMark(size: size * .86),
          ),
          Positioned(
            right: -1,
            bottom: -1,
            child: Container(
              width: size * .4,
              height: size * .4,
              decoration: BoxDecoration(
                color: AppTheme.green,
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.paper, width: 1.5),
              ),
              child: Icon(
                Icons.chat_bubble_rounded,
                size: size * .23,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
