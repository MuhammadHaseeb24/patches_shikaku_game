import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/app_state.dart';

class _Blob {
  final double x, y, size, phase;
  final int loops, sway, kind;
  _Blob(this.x, this.y, this.size, this.phase, this.loops, this.sway, this.kind);
}

/// Futuristic animated background. Style comes from Settings → Style:
/// 0 = space grid, 1 = aurora, 2 = clean gradient.
class AnimatedBackground extends StatefulWidget {
  final Color top;
  final Color bottom;
  final Color? accent;
  final Widget? child;
  final int count;

  const AnimatedBackground({super.key, required this.top, required this.bottom, this.accent, this.child, this.count = 14});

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
      (i) => _Blob(r.nextDouble(), r.nextDouble(), 14 + r.nextDouble() * 46, r.nextDouble(), 1 + r.nextInt(3), 1 + r.nextInt(3), r.nextInt(3)),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = context.select<AppState, int>((a) => a.bgStyle);
    return RepaintBoundary(
      child: CustomPaint(
        painter: _BgPainter(_c, _blobs, widget.top, widget.bottom, widget.accent ?? const Color(0xFF4DE1FF), style),
        child: SizedBox.expand(child: widget.child),
      ),
    );
  }
}

class _BgPainter extends CustomPainter {
  final Animation<double> t;
  final List<_Blob> blobs;
  final Color top, bottom, accent;
  final int style;

  _BgPainter(this.t, this.blobs, this.top, this.bottom, this.accent, this.style) : super(repaint: t);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [top, bottom]).createShader(rect),
    );
    final v = t.value;

    if (style == 0) _grid(canvas, size, v);
    if (style == 1) _aurora(canvas, size, v);

    // floating glass shapes
    for (final b in blobs) {
      final y = (((b.y - v * b.loops) % 1.0) + 1.0) % 1.0;
      final x = b.x + math.sin((v * b.sway + b.phase) * math.pi * 2) * 0.04;
      final c = Offset(x * size.width, y * size.height);
      final a = 0.07 + 0.07 * (b.size / 60);
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(v * math.pi * 2 * (b.kind == 0 ? 1 : -1) * b.sway);
      final fill = Paint()..color = (b.kind == 1 ? accent : Colors.white).o(a);
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = (b.kind == 1 ? accent : Colors.white).o(a * 2.2);
      if (b.kind == 2) {
        canvas.drawCircle(Offset.zero, b.size * 0.5, fill);
        canvas.drawCircle(Offset.zero, b.size * 0.5, line);
      } else {
        final rr = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: b.size, height: b.size), Radius.circular(b.size * 0.28));
        canvas.drawRRect(rr, fill);
        canvas.drawRRect(rr, line);
      }
      canvas.restore();
    }
  }

  // moving perspective grid "floor" + soft horizon glow
  void _grid(Canvas canvas, Size size, double v) {
    final horizon = size.height * 0.58;
    canvas.drawRect(
      Rect.fromLTWH(0, horizon - 70, size.width, 140),
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [accent.o(0), accent.o(0.22), accent.o(0)])
            .createShader(Rect.fromLTWH(0, horizon - 70, size.width, 140)),
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final h = size.height - horizon;
    // horizontal lines moving towards the viewer
    for (int i = 0; i < 9; i++) {
      final f = ((i + v * 60) % 9) / 9.0; // 0..1
      final y = horizon + h * f * f;
      line.color = accent.o(0.05 + 0.2 * f);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
    // converging vertical lines
    for (int i = -8; i <= 8; i++) {
      final xb = size.width / 2 + i * size.width * 0.16;
      line.color = accent.o(0.14);
      canvas.drawLine(Offset(size.width / 2 + i * size.width * 0.02, horizon), Offset(xb, size.height), line);
    }
  }

  void _aurora(Canvas canvas, Size size, double v) {
    for (int i = 0; i < 3; i++) {
      final cx = size.width * (0.2 + 0.3 * i + 0.1 * math.sin((v * (i + 1) + i) * math.pi * 2));
      final cy = size.height * (0.25 + 0.25 * i + 0.05 * math.cos((v * (i + 1)) * math.pi * 2));
      final col = i == 0 ? accent : (i == 1 ? const Color(0xFFA66BFF) : const Color(0xFFFF6B8A));
      canvas.drawCircle(
        Offset(cx, cy),
        size.shortestSide * 0.55,
        Paint()
          ..color = col.o(0.22)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.shortestSide * 0.25),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BgPainter old) => old.top != top || old.bottom != bottom || old.style != style || old.accent != accent;
}
