import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../app/app_theme.dart';
import '../../../shared/branding/brain_mark.dart';

class StartupGate extends StatefulWidget {
  const StartupGate({required this.child, this.enabled = true, super.key});
  final Widget child;
  final bool enabled;
  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> {
  Timer? _timer;
  bool _ready = false;
  @override
  void initState() {
    super.initState();
    if (!widget.enabled) {
      _ready = true;
      return;
    }
    _timer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _ready || !widget.enabled ? widget.child : const StartupScreen();
}

class StartupScreen extends StatefulWidget {
  const StartupScreen({super.key});
  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<StartupScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
      _pulse.value = 0;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.paper,
    body: Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(painter: const _NeuralGardenPainter()),
        ),
        Center(
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, child) => Transform.scale(
                    scale: 1 + Curves.easeInOut.transform(_pulse.value) * .055,
                    child: child,
                  ),
                  child: const BrainMark(size: 178),
                ),
                const SizedBox(height: 18),
                const Text(
                  'mindcare',
                  style: TextStyle(
                    color: AppTheme.forest,
                    fontSize: 40,
                    letterSpacing: -1.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 13),
                const Text(
                  'Room to feel. Space to grow.',
                  style: TextStyle(
                    color: AppTheme.mutedInk,
                    fontSize: 14,
                    letterSpacing: .3,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Positioned(
          bottom: 48,
          left: 24,
          right: 24,
          child: Text(
            'A LITTLE CARE FOR YOUR MIND',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.leaf,
              letterSpacing: 2,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class _NeuralGardenPainter extends CustomPainter {
  const _NeuralGardenPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final wash = Paint()..color = const Color(0xFFDDEFCB);
    canvas.drawCircle(Offset(size.width * .12, -50), size.width * .58, wash);
    canvas.drawCircle(
      Offset(size.width * 1.06, size.height * 1.03),
      size.width * .67,
      wash..color = const Color(0xFFE6F3D6),
    );
    final stroke = Paint()
      ..color = AppTheme.green.withValues(alpha: .16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final dot = Paint()..color = AppTheme.green.withValues(alpha: .35);
    for (final anchor in [
      Offset(size.width * .08, 35),
      Offset(size.width * .68, size.height - 40),
    ]) {
      for (var i = 0; i < 5; i++) {
        final center = anchor + Offset(i * 47.0, (i.isEven ? 0 : 1) * 36.0);
        final vertices = List.generate(
          6,
          (n) =>
              center +
              Offset(
                math.cos(n * math.pi / 3) * 36,
                math.sin(n * math.pi / 3) * 36,
              ),
        );
        final path = Path()..addPolygon(vertices, true);
        canvas.drawPath(path, stroke);
        for (final point in vertices) {
          canvas.drawCircle(point, 2.4, dot);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_NeuralGardenPainter oldDelegate) => false;
}
