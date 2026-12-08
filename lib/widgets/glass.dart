import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Translucent futuristic card with a thin glowing border.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? glow;
  final VoidCallback? onTap;

  const GlassCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 22, this.glow, this.onTap});

  @override
  Widget build(BuildContext context) {
    final g = glow ?? Colors.white;
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white.o(0.14), Colors.white.o(0.05)]),
        border: Border.all(color: g.o(glow == null ? 0.2 : 0.55), width: 1.3),
        boxShadow: glow == null ? null : [BoxShadow(color: glow!.o(0.25), blurRadius: 18, spreadRadius: 0)],
      ),
      child: child,
    );
    if (onTap == null) return card;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: card);
  }
}

/// Neon text: bright fill with a coloured glow.
class GlowText extends StatelessWidget {
  final String text;
  final double size;
  final Color color;
  final double letterSpacing;
  final FontWeight weight;
  final TextAlign? align;

  const GlowText(this.text, {super.key, required this.size, this.color = Colors.white, this.letterSpacing = 1, this.weight = FontWeight.w900, this.align});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: align,
      style: TextStyle(
        fontSize: size,
        fontWeight: weight,
        letterSpacing: letterSpacing,
        color: Colors.white,
        shadows: [
          Shadow(color: color.o(0.95), blurRadius: size * 0.35),
          Shadow(color: color.o(0.6), blurRadius: size * 0.8),
        ],
      ),
    );
  }
}
