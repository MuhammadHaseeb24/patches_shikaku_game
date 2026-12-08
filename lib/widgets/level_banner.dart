import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import 'glass.dart';

/// "LEVEL 12" banner that swooshes across the screen when a level starts.
class LevelBanner extends StatefulWidget {
  final int level;
  final String subtitle;
  final Color color;
  const LevelBanner({super.key, required this.level, required this.subtitle, required this.color});

  @override
  State<LevelBanner> createState() => _LevelBannerState();
}

class _LevelBannerState extends State<LevelBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = uiScale(context);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final v = _c.value;
          if (v >= 1) return const SizedBox.shrink();
          final inT = Curves.easeOutCubic.transform(cl(v / 0.25, 0.0, 1.0));
          final outT = Curves.easeIn.transform(cl((v - 0.72) / 0.28, 0.0, 1.0));
          final dx = (1 - inT) * -260 + outT * 260;
          final opacity = cl(inT * (1 - outT), 0.0, 1.0);
          return Center(
            child: Opacity(
              opacity: opacity,
              child: Transform.translate(
                offset: Offset(dx, 0),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 34 * s, vertical: 16 * s),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    gradient: LinearGradient(colors: [Colors.black.o(0), const Color(0xFF0B0F2E).o(0.85), const Color(0xFF0B0F2E).o(0.85), Colors.black.o(0)]),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GlowText('LEVEL ${widget.level}', size: 38 * s, color: widget.color, letterSpacing: 4),
                      SizedBox(height: 4 * s),
                      Text(widget.subtitle, style: TextStyle(color: Colors.white.o(0.85), fontWeight: FontWeight.w800, letterSpacing: 3, fontSize: 13 * s)),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
