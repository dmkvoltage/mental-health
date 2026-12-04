import 'dart:math' as math;
import 'package:flutter/material.dart';

/// A quiet neural garden, painted behind the conversation without intercepting it.
class ChatBackdrop extends StatelessWidget {
  const ChatBackdrop({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Positioned.fill(
        child: IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _NeuralGardenWallpaper(
                MediaQuery.sizeOf(context).height,
              ),
            ),
          ),
        ),
      ),
      child,
    ],
  );
}

class _NeuralGardenWallpaper extends CustomPainter {
  const _NeuralGardenWallpaper(this.sceneHeight);
  final double sceneHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final scene = Rect.fromLTWH(0, 0, size.width, sceneHeight);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(
      scene,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF1F8EC), Color(0xFFFCFBF7), Color(0xFFF1F7F0)],
          stops: [0, .48, 1],
        ).createShader(scene),
    );

    // Soft pools of colour keep the centre calm and the edges softly luminous.
    _wash(
      canvas,
      Offset(size.width * .05, 30),
      size.width * .74,
      const Color(0xFFD5ECC5),
      .65,
    );
    _wash(
      canvas,
      Offset(size.width * 1.03, sceneHeight * .38),
      size.width * .65,
      const Color(0xFFE9E2F2),
      .32,
    );
    _wash(
      canvas,
      Offset(size.width * .92, sceneHeight * .85),
      size.width * .9,
      const Color(0xFFCDE8D2),
      .58,
    );
    _wash(
      canvas,
      Offset(size.width * .03, sceneHeight * .74),
      size.width * .48,
      const Color(0xFFF3E8D5),
      .42,
    );

    // The splash screen's neural geometry becomes a finer, open wallpaper.
    _network(canvas, Offset(size.width - 16, 23), 30, -.18);
    _network(canvas, Offset(-17, sceneHeight * .7), 34, .25);
    _contours(canvas, size.width, sceneHeight);
    _sprig(canvas, Offset(size.width + 8, sceneHeight * .82), 1);
    if (size.width > 650) {
      _sprig(canvas, Offset(12, sceneHeight * .31), -.8);
    }
    canvas.restore();
  }

  void _wash(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    double opacity,
  ) {
    final bounds = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: opacity),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 1],
        ).createShader(bounds),
    );
  }

  void _network(Canvas canvas, Offset anchor, double radius, double angle) {
    canvas.save();
    canvas.translate(anchor.dx, anchor.dy);
    canvas.rotate(angle);
    final stroke = Paint()
      ..color = const Color(0xFF71AF69).withValues(alpha: .17)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .85;
    final dot = Paint()..color = const Color(0xFF73AF68).withValues(alpha: .24);
    for (var index = 0; index < 7; index++) {
      final center = Offset(
        (index % 3 - 1) * radius * 1.75,
        (index ~/ 3) * radius * 1.5,
      );
      final vertices = List.generate(
        6,
        (n) =>
            center +
            Offset(
              math.cos(math.pi / 6 + n * math.pi / 3) * radius,
              math.sin(math.pi / 6 + n * math.pi / 3) * radius,
            ),
      );
      final path = Path()..addPolygon(vertices, true);
      if (index == 1 || index == 5) {
        canvas.drawPath(
          path,
          Paint()..color = const Color(0xFFB5D8A2).withValues(alpha: .13),
        );
      }
      canvas.drawPath(path, stroke);
      for (final point in vertices) {
        canvas.drawCircle(point, 1.7, dot);
      }
    }
    canvas.restore();
  }

  void _contours(Canvas canvas, double width, double height) {
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..color = const Color(0xFF91B995).withValues(alpha: .12);
    for (var i = 0; i < 4; i++) {
      final inset = i * 17.0;
      canvas.drawPath(
        Path()
          ..moveTo(-70, height * .91 + inset)
          ..cubicTo(
            width * .16,
            height * .7 + inset,
            width * .53,
            height * 1.1 + inset,
            width + 65,
            height * .88 + inset,
          ),
        pen,
      );
    }
  }

  void _sprig(Canvas canvas, Offset origin, double scale) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale, scale.abs());
    final stem = Paint()
      ..color = const Color(0xFF82AF85).withValues(alpha: .19)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(0, 88)
        ..cubicTo(-63, 30, -33, -65, -83, -127),
      stem,
    );
    for (var i = 0; i < 5; i++) {
      final y = 42.0 - i * 30;
      final x = -32.0 - i * 6;
      final side = i.isEven ? -1.0 : 1.0;
      final leaf = Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(x + side * 32, y - 8, x + side * 29, y - 34)
        ..quadraticBezierTo(x + side * 5, y - 31, x, y)
        ..close();
      canvas.drawPath(
        leaf,
        Paint()..color = const Color(0xFFA5CAA0).withValues(alpha: .17),
      );
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..lineTo(x + side * 22, y - 26),
        stem,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_NeuralGardenWallpaper oldDelegate) =>
      oldDelegate.sceneHeight != sceneHeight;
}
