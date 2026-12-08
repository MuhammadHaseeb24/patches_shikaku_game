import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';

class _Blob {
  final double x, y, size, phase;
  final int loops, sway, kind;
  _Blob(this.x, this.y, this.size, this.phase, this.loops, this.sway, this.kind);
}

/// Gradient background with slowly floating translucent blocks.
class AnimatedBackground extends StatefulWidget {
  final Color top;
  final Color bottom;
  final Widget? child;
  final int count;

  const AnimatedBackground({super.key, required this.top, required this.bottom, this.child, this.count = 16});

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 60))..repeat();
  late final List<_Blob> _blobs;

  @override
  void initState() {
    super.initState();
    final r = math.Random(42);
    _blobs = List.generate(
      widget.count,
      (i) => _Blob(r.nextDouble(), r.nextDouble(), 18 + r.nextDouble() * 56, r.nextDouble(), 1 + r.nextInt(3), 1 + r.nextInt(3), r.nextInt(3)),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BgPainter(_c, _blobs, widget.top, widget.bottom),
      child: SizedBox.expand(child: widget.child),
    );
  }
}

class _BgPainter extends CustomPainter {
  final Animation<double> t;
  final List<_Blob> blobs;
  final Color top, bottom;

  _BgPainter(this.t, this.blobs, this.top, this.bottom) : super(repaint: t);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [top, bottom]).createShader(rect),
    );
    final v = t.value;
    for (final b in blobs) {
      final y = (((b.y - v * b.loops) % 1.0) + 1.0) % 1.0;
      final x = b.x + math.sin((v * b.sway + b.phase) * math.pi * 2) * 0.04;
      final c = Offset(x * size.width, y * size.height);
      final paint = Paint()..color = Colors.white.o(0.10 + 0.08 * (b.size / 74));
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(v * math.pi * 2 * (b.kind == 0 ? 1 : -1) * b.sway);
      if (b.kind == 2) {
        canvas.drawCircle(Offset.zero, b.size * 0.5, paint);
      } else {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: b.size, height: b.size), Radius.circular(b.size * 0.28)), paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _BgPainter old) => old.top != top || old.bottom != bottom;
}
