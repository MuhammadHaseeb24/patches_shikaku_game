import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';

class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key});

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _P {
  final double x, vx, vy, spin, size;
  final Color color;
  final bool round;
  _P(this.x, this.vx, this.vy, this.spin, this.size, this.color, this.round);
}

class _ConfettiBurstState extends State<ConfettiBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600))..forward();
  late final List<_P> _ps;

  @override
  void initState() {
    super.initState();
    final r = math.Random(9);
    _ps = List.generate(
      90,
      (i) => _P(
        r.nextDouble(),
        (r.nextDouble() - 0.5) * 0.5,
        0.2 + r.nextDouble() * 0.9,
        (r.nextDouble() - 0.5) * 14,
        6 + r.nextDouble() * 8,
        AppColors.blocks[r.nextInt(5)],
        r.nextBool(),
      ),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(child: CustomPaint(painter: _ConfettiPainter(_c, _ps), size: Size.infinite));
  }
}

class _ConfettiPainter extends CustomPainter {
  final Animation<double> t;
  final List<_P> ps;
  _ConfettiPainter(this.t, this.ps) : super(repaint: t);

  @override
  void paint(Canvas canvas, Size size) {
    final sec = t.value * 3.6;
    for (final p in ps) {
      final x = (p.x + p.vx * sec) * size.width;
      final y = -30 + (p.vy * sec + 0.55 * sec * sec) * size.height * 0.55;
      if (y > size.height + 20) continue;
      final fade = cl(1.0 - (t.value - 0.8) / 0.2, 0.0, 1.0);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * sec);
      final paint = Paint()..color = p.color.o(fade);
      if (p.round) {
        canvas.drawCircle(Offset.zero, p.size * 0.5, paint);
      } else {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.55), const Radius.circular(2)), paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => false;
}
