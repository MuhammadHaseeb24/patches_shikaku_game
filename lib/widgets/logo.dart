import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';
import 'chunky.dart';

/// The Patches logo: a 3×3 board tiled by five coloured blocks.
/// [progress] 0→1 drops the blocks in one after another.
class PatchesLogo extends StatelessWidget {
  final double size;
  final double progress;
  const PatchesLogo({super.key, this.size = 120, this.progress = 1});

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: size, height: size, child: CustomPaint(painter: _LogoPainter(progress)));
  }
}

class _LogoPainter extends CustomPainter {
  final double progress;
  _LogoPainter(this.progress);

  // r0, r1, c0, c1, colour, label
  static const _blocks = [
    [0, 1, 0, 1, 3, 4],
    [0, 2, 2, 2, 0, 3],
    [2, 2, 0, 0, 1, 1],
    [2, 2, 1, 1, 4, 1],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final g = s * 0.04;
    final cs = (s * 0.92 - 2 * g) / 3;
    final x0 = s * 0.04;
    final y0 = s * 0.02;
    final depth = s * 0.06;

    for (int i = 0; i < _blocks.length; i++) {
      final b = _blocks[i];
      final p = cl((progress * 1.7 - i * 0.18), 0.0, 1.0);
      if (p <= 0) continue;
      final e = Curves.bounceOut.transform(p);
      final dy = -(1 - e) * s * 0.7;
      final left = x0 + b[2] * (cs + g);
      final topY = y0 + b[0] * (cs + g) + dy;
      final w = (b[3] - b[2] + 1) * cs + (b[3] - b[2]) * g;
      final h = (b[1] - b[0] + 1) * cs + (b[1] - b[0]) * g;
      final rect = RRect.fromRectAndRadius(Rect.fromLTWH(left, topY, w, h), Radius.circular(cs * 0.22));
      canvas.save();
      canvas.saveLayer(null, Paint()..color = Colors.white.o(cl(p * 2, 0.0, 1.0)));
      drawChunky(canvas, rect, AppColors.blocks[b[4]], depth);
      final tp = TextPainter(
        text: TextSpan(text: '${b[5]}', style: TextStyle(color: Colors.white, fontSize: cs * 0.55, fontWeight: FontWeight.w900)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, rect.center - Offset(tp.width / 2, tp.height / 2));
      canvas.restore();
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _LogoPainter old) => old.progress != progress;
}

/// Tiny helper so other files don't need dart:math just for pi.
const double kPi = math.pi;
