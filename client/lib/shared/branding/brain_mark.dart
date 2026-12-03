import 'package:flutter/material.dart';

/// Original vector brain mark; mirrors assets/brand/brain-mark.svg.
class BrainMark extends StatelessWidget {
  const BrainMark({this.size = 100, super.key});
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'MindCare brain logo',
    image: true,
    child: CustomPaint(size: Size.square(size), painter: const _BrainPainter()),
  );
}

class _BrainPainter extends CustomPainter {
  const _BrainPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final fill = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF85D35B), Color(0xFF2DAA35)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(const Rect.fromLTWH(0, 0, 100, 100));
    final left = Path()
      ..moveTo(48, 82)
      ..cubicTo(39, 91, 25, 87, 22, 77)
      ..cubicTo(10, 77, 5, 64, 11, 54)
      ..cubicTo(4, 42, 12, 30, 24, 29)
      ..cubicTo(22, 17, 36, 9, 45, 17)
      ..cubicTo(48, 19, 48, 22, 48, 26)
      ..close();
    canvas.drawPath(left, fill);
    canvas.save();
    canvas.translate(100, 0);
    canvas.scale(-1, 1);
    canvas.drawPath(left, fill);
    canvas.restore();
    final folds = Path()
      ..moveTo(34, 27)
      ..cubicTo(23, 24, 18, 33, 24, 41)
      ..moveTo(24, 41)
      ..cubicTo(14, 43, 15, 55, 25, 57)
      ..moveTo(25, 57)
      ..cubicTo(24, 48, 36, 45, 40, 52)
      ..cubicTo(44, 60, 36, 64, 31, 63)
      ..cubicTo(25, 63, 25, 70, 30, 73)
      ..moveTo(38, 38)
      ..cubicTo(33, 34, 28, 36, 24, 41)
      ..moveTo(35, 79)
      ..cubicTo(43, 80, 46, 73, 45, 67);
    final line = Paint()
      ..color = const Color(0xFFF9FFF3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(folds, line);
    canvas.save();
    canvas.translate(100, 0);
    canvas.scale(-1, 1);
    canvas.drawPath(folds, line);
    canvas.restore();
    canvas.drawLine(
      const Offset(50, 83),
      const Offset(50, 93),
      Paint()
        ..color = const Color(0xFF36AC3B)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_BrainPainter oldDelegate) => false;
}
