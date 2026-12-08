import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/cell.dart';
import '../providers/app_state.dart';

/// Draws a "chunky" 2.5D block: a darker side extruded downwards + a lit top.
void drawChunky(Canvas canvas, RRect top, Color color, double depth, {bool gloss = true}) {
  final side = color.darken(0.2);
  final steps = depth.ceil() < 1 ? 1 : depth.ceil();
  for (int i = steps; i >= 1; i--) {
    canvas.drawRRect(top.shift(Offset(0, depth * i / steps)), Paint()..color = side);
  }
  canvas.drawRRect(
    top,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [color.lighten(0.08), color],
      ).createShader(top.outerRect),
  );
  if (gloss) {
    canvas.drawRRect(
      top.deflate(top.shortestSide * 0.06),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, top.shortestSide * 0.05)
        ..color = Colors.white.o(0.28),
    );
  }
}

/// Small outline icon showing the square / wide / tall constraint.
void drawShapeIcon(Canvas canvas, ShapeConstraint shape, Offset c, double u, Color color) {
  if (shape == ShapeConstraint.none) return;
  final paint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(1.4, u * 0.2)
    ..strokeJoin = StrokeJoin.round;
  double w = u, h = u;
  if (shape == ShapeConstraint.wide) {
    w = u * 1.7;
    h = u * 0.85;
  } else if (shape == ShapeConstraint.tall) {
    w = u * 0.85;
    h = u * 1.7;
  }
  canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: w, height: h), Radius.circular(u * 0.2)), paint);
}

class ChunkyButton extends StatefulWidget {
  final Widget child;
  final Color color;
  final VoidCallback? onTap;
  final double height;
  final double? width;
  final double radius;
  final double depth;

  const ChunkyButton({
    super.key,
    required this.child,
    required this.color,
    required this.onTap,
    this.height = 56,
    this.width,
    this.radius = 18,
    this.depth = 6,
  });

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final base = enabled ? widget.color : const Color(0xFFC9CCDD);
    final h = widget.height;
    final dp = widget.depth;
    final br = BorderRadius.circular(widget.radius);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapUp: enabled ? (_) => setState(() => _down = false) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      onTap: enabled
          ? () {
              context.read<AppState>().tick();
              widget.onTap!();
            }
          : null,
      child: SizedBox(
        width: widget.width,
        height: h + dp,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: h,
              child: DecoratedBox(decoration: BoxDecoration(color: base.darken(0.2), borderRadius: br, boxShadow: enabled ? [BoxShadow(color: base.o(0.45), blurRadius: 16, offset: const Offset(0, 6))] : null)),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 70),
              left: 0,
              right: 0,
              bottom: _down ? 0 : dp,
              height: h,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: br,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [base.lighten(0.07), base],
                  ),
                  border: Border.all(color: Colors.white.o(0.35), width: 1.5),
                ),
                child: widget.child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Label (+ optional icon) used inside ChunkyButton.
class ButtonLabel extends StatelessWidget {
  final String text;
  final IconData? icon;
  final double size;
  const ButtonLabel(this.text, {super.key, this.icon, this.size = 18});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, color: Colors.white, size: size + 4), SizedBox(width: size * 0.4)],
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white,
              fontSize: size,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              shadows: [Shadow(color: Colors.black.o(0.25), offset: const Offset(0, 1.5), blurRadius: 2)],
            ),
          ),
        ),
      ],
    );
  }
}

class OutlinedText extends StatelessWidget {
  final String text;
  final double size;
  final Color fill;
  final Color stroke;
  final double strokeWidth;
  final double letterSpacing;
  final Offset shadow;

  const OutlinedText(
    this.text, {
    super.key,
    required this.size,
    this.fill = Colors.white,
    this.stroke = AppColors.ink,
    this.strokeWidth = 6,
    this.letterSpacing = 2,
    this.shadow = const Offset(0, 5),
  });

  @override
  Widget build(BuildContext context) {
    TextStyle base() => TextStyle(fontSize: size, fontWeight: FontWeight.w900, letterSpacing: letterSpacing, height: 1.0);
    Paint strokePaint() => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeJoin = StrokeJoin.round
      ..color = stroke;
    return Stack(
      children: [
        Transform.translate(
          offset: shadow,
          child: Text(text, style: base().copyWith(foreground: strokePaint())),
        ),
        Text(text, style: base().copyWith(foreground: strokePaint())),
        Text(text, style: base().copyWith(color: fill)),
      ],
    );
  }
}

/// Gently bobs its child up and down.
class Floating extends StatefulWidget {
  final Widget child;
  final double amplitude;
  const Floating({super.key, required this.child, this.amplitude = 8});

  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, (Curves.easeInOut.transform(_c.value) - 0.5) * 2 * widget.amplitude),
        child: child,
      ),
      child: widget.child,
    );
  }
}
