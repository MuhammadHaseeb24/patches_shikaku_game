import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../providers/app_state.dart';
import '../providers/game_provider.dart';
import '../services/audio_service.dart';
import '../widgets/chunky.dart';
import 'game_screen.dart';

double _xFrac(int level) => 0.5 + 0.27 * math.sin(level * 0.9);

class LevelMapScreen extends StatefulWidget {
  const LevelMapScreen({super.key});

  @override
  State<LevelMapScreen> createState() => _LevelMapScreenState();
}

class _LevelMapScreenState extends State<LevelMapScreen> with SingleTickerProviderStateMixin {
  static const double _padBottom = 70;
  static const double _padTop = 130;

  final ScrollController _sc = ScrollController();
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);
  final ValueNotifier<int> _center = ValueNotifier<int>(1);
  double _ext = 112;

  @override
  void initState() {
    super.initState();
    _sc.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _jumpTo(context.read<AppState>().unlockedLevel, animate: false);
    });
  }

  @override
  void dispose() {
    _sc.dispose();
    _pulse.dispose();
    _center.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_sc.hasClients) return;
    final vh = _sc.position.viewportDimension;
    final lvl = ((_sc.offset + vh / 2 - _padBottom) / _ext).floor() + 1;
    final v = cli(lvl, 1, kMaxLevel);
    if (v != _center.value) _center.value = v;
  }

  void _jumpTo(int level, {bool animate = true}) {
    if (!_sc.hasClients) return;
    final vh = _sc.position.viewportDimension;
    var target = _padBottom + (level - 1) * _ext + _ext / 2 - vh / 2;
    final max = _sc.position.maxScrollExtent;
    if (target < 0) target = 0;
    if (target > max) target = max;
    if (animate) {
      _sc.animateTo(target, duration: const Duration(milliseconds: 700), curve: Curves.easeInOutCubic);
    } else {
      _sc.jumpTo(target);
    }
  }

  void _open(int level) {
    final app = context.read<AppState>();
    if (!app.isUnlocked(level)) {
      AudioService.instance.sfx(Sfx.error);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('Level $level is locked – finish level ${app.unlockedLevel} first!', style: const TextStyle(fontWeight: FontWeight.w700)),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 1600),
        ));
      return;
    }
    context.read<GameProvider>().loadLevel(level);
    Navigator.of(context).push(fadeRoute(const GameScreen()));
  }

  Future<void> _goToDialog() async {
    final app = context.read<AppState>();
    final ctrl = TextEditingController();
    final maxL = kUnlockAll ? kMaxLevel : app.unlockedLevel;
    final v = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Go to level'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(hintText: '1 – $maxL'),
          onSubmitted: (t) => Navigator.pop(ctx, int.tryParse(t)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text)), child: const Text('Go')),
        ],
      ),
    );
    if (v != null) _jumpTo(cli(v, 1, kMaxLevel));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = uiScale(context);
    _ext = 112 * s;

    return Scaffold(
      body: Stack(
        children: [
          ListView.builder(
            controller: _sc,
            reverse: true,
            itemExtent: _ext,
            itemCount: kMaxLevel,
            padding: const EdgeInsets.only(top: _padTop, bottom: _padBottom),
            itemBuilder: (ctx, i) => _MapItem(level: i + 1, ext: _ext, scale: s, app: app, pulse: _pulse, onTap: _open),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black.o(0.45), Colors.black.o(0)]),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(12 * s, 6 * s, 12 * s, 24 * s),
                  child: Row(
                    children: [
                      ChunkyButton(
                        width: 46 * s,
                        height: 42 * s,
                        radius: 14,
                        depth: 5,
                        color: AppColors.btnBlue,
                        onTap: () => Navigator.of(context).pop(),
                        child: Icon(Icons.arrow_back_rounded, color: Colors.white, size: 24 * s),
                      ),
                      Expanded(
                        child: ValueListenableBuilder<int>(
                          valueListenable: _center,
                          builder: (_, lvl, __) {
                            final t = WorldTheme.of(lvl);
                            return Column(
                              children: [
                                Text('WORLD ${WorldTheme.worldNumber(lvl)}', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18 * s, letterSpacing: 1.5, shadows: [Shadow(color: Colors.black.o(0.5), blurRadius: 6)])),
                                Text(t.name, style: TextStyle(color: Colors.white.o(0.92), fontWeight: FontWeight.w700, fontSize: 13 * s, shadows: [Shadow(color: Colors.black.o(0.5), blurRadius: 6)])),
                              ],
                            );
                          },
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 6 * s),
                        decoration: BoxDecoration(color: Colors.white.o(0.9), borderRadius: BorderRadius.circular(20)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.star_rounded, color: const Color(0xFFFFB300), size: 20 * s),
                            Text(' ${app.totalStars}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15 * s, color: AppColors.ink)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: 14 * s,
            bottom: 20 * s,
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ChunkyButton(
                    width: 52 * s,
                    height: 46 * s,
                    radius: 16,
                    depth: 5,
                    color: AppColors.btnPurple,
                    onTap: _goToDialog,
                    child: Icon(Icons.tag_rounded, color: Colors.white, size: 26 * s),
                  ),
                  SizedBox(height: 4 * s),
                  ChunkyButton(
                    width: 52 * s,
                    height: 46 * s,
                    radius: 16,
                    depth: 5,
                    color: AppColors.btnOrange,
                    onTap: () => _jumpTo(app.unlockedLevel),
                    child: Icon(Icons.my_location_rounded, color: Colors.white, size: 26 * s),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapItem extends StatelessWidget {
  final int level;
  final double ext;
  final double scale;
  final AppState app;
  final Animation<double> pulse;
  final void Function(int) onTap;

  const _MapItem({required this.level, required this.ext, required this.scale, required this.app, required this.pulse, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      final innerW = math.min(w, 560.0);
      final left0 = (w - innerW) / 2;
      final x = left0 + _xFrac(level) * innerW;
      final stars = app.stars[level] ?? 0;
      final unlocked = app.isUnlocked(level);
      final isCurrent = level == app.unlockedLevel && stars == 0;
      final size = 62.0 * scale;
      final theme = WorldTheme.of(level);

      final Color base = stars > 0 ? AppColors.btnGreen : (unlocked ? AppColors.btnOrange : AppColors.btnGrey);

      Widget face = Stack(
        alignment: Alignment.center,
        children: [
          Positioned(top: 5 * scale, child: Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: base.darken(0.2)))),
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [base.lighten(0.08), base]),
              border: Border.all(color: Colors.white.o(0.7), width: 3),
            ),
            child: unlocked
                ? Text('$level', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: (level >= 1000 ? 18 : 22) * scale, shadows: [Shadow(color: Colors.black.o(0.3), offset: const Offset(0, 1.5), blurRadius: 2)]))
                : Icon(Icons.lock_rounded, color: Colors.white.o(0.85), size: 26 * scale),
          ),
        ],
      );

      if (isCurrent) {
        face = AnimatedBuilder(
          animation: pulse,
          builder: (_, child) => Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: size + 24 * pulse.value * scale,
                height: size + 24 * pulse.value * scale,
                decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.btnOrange.o(0.35 * (1 - pulse.value))),
              ),
              Transform.scale(scale: 1 + 0.06 * pulse.value, child: child),
            ],
          ),
          child: face,
        );
      }

      final nodeBox = size + 28 * scale;
      return Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _SegmentPainter(level, w, left0, innerW, scale))),
          Positioned(
            left: x - nodeBox / 2,
            top: ext / 2 - size / 2 - 8 * scale,
            width: nodeBox,
            height: size + 40 * scale,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onTap(level),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(width: nodeBox, height: size + 8 * scale, child: Center(child: face)),
                  if (stars > 0)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        3,
                        (i) => Icon(Icons.star_rounded, size: 17 * scale, color: i < stars ? const Color(0xFFFFC145) : Colors.white.o(0.55)),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (level % 100 == 1)
            Positioned(
              left: 12 * scale,
              bottom: 6 * scale,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12 * scale, vertical: 5 * scale),
                decoration: BoxDecoration(color: theme.accent, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.o(0.8), width: 2)),
                child: Text('WORLD ${WorldTheme.worldNumber(level)} · ${theme.name}', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11 * scale, letterSpacing: 0.6)),
              ),
            ),
        ],
      );
    });
  }
}

class _SegmentPainter extends CustomPainter {
  final int level;
  final double width, left0, innerW, scale;
  _SegmentPainter(this.level, this.width, this.left0, this.innerW, this.scale);

  double _x(int l) => left0 + _xFrac(cli(l, 1, kMaxLevel)) * innerW;

  @override
  void paint(Canvas canvas, Size size) {
    final theme = WorldTheme.of(level);
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [WorldTheme.bgAt((level - 1).toDouble()), WorldTheme.bgAt(level.toDouble())],
        ).createShader(rect),
    );

    // decorations on the side opposite the node
    final rnd = math.Random(level * 31 + 5);
    final onLeft = _xFrac(level) > 0.5;
    final count = 1 + rnd.nextInt(2);
    for (int i = 0; i < count; i++) {
      final fx = onLeft ? 0.04 + rnd.nextDouble() * 0.22 : 0.74 + rnd.nextDouble() * 0.22;
      final base = Offset(left0 + fx * innerW + (width - innerW) * (onLeft ? 0 : 0), size.height * (0.3 + rnd.nextDouble() * 0.55));
      _deco(canvas, theme, base, (22 + rnd.nextDouble() * 16) * scale);
    }

    // road
    final xc = _x(level);
    final p0 = Offset(level > 1 ? (_x(level - 1) + xc) / 2 : xc, size.height);
    final p1 = Offset(xc, size.height / 2);
    final p2 = Offset(level < kMaxLevel ? (xc + _x(level + 1)) / 2 : xc, 0);
    final path = Path()
      ..moveTo(p0.dx, p0.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, stroke..strokeWidth = 40 * scale..color = Colors.black.o(0.16));
    canvas.drawPath(path, stroke..strokeWidth = 34 * scale..color = theme.road);
    canvas.drawPath(path, stroke..strokeWidth = 4 * scale..color = Colors.white.o(0.55));
  }

  void _deco(Canvas canvas, WorldTheme t, Offset b, double u) {
    final p = Paint();
    switch (t.deco) {
      case 0: // tree
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(b.dx - u * 0.1, b.dy - u * 0.2, u * 0.2, u * 0.7), const Radius.circular(3)), p..color = const Color(0xFF8B5A2B));
        canvas.drawCircle(Offset(b.dx, b.dy - u * 0.45), u * 0.55, p..color = t.accent);
        canvas.drawCircle(Offset(b.dx - u * 0.18, b.dy - u * 0.6), u * 0.22, p..color = Colors.white.o(0.25));
        break;
      case 1: // lollipop
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(b.dx - 2, b.dy, 4, u * 0.9), const Radius.circular(2)), p..color = Colors.white);
        canvas.drawCircle(Offset(b.dx, b.dy), u * 0.5, p..color = t.accent);
        canvas.drawCircle(Offset(b.dx, b.dy), u * 0.3, p..color = Colors.white.o(0.7));
        canvas.drawCircle(Offset(b.dx, b.dy), u * 0.12, p..color = t.accent);
        break;
      case 2: // bubbles
        for (int i = 0; i < 3; i++) {
          final r = u * (0.35 - i * 0.08);
          final o = Offset(b.dx + i * u * 0.35, b.dy - i * u * 0.5);
          canvas.drawCircle(o, r, p..color = Colors.white.o(0.22));
          canvas.drawCircle(
            o,
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = Colors.white.o(0.7),
          );
        }
        break;
      case 3: // cactus
        final g = const Color(0xFF4E9A52);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(b.dx - u * 0.14, b.dy - u * 0.7, u * 0.28, u * 1.1), Radius.circular(u * 0.14)), p..color = g);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(b.dx - u * 0.5, b.dy - u * 0.4, u * 0.28, u * 0.5), Radius.circular(u * 0.14)), p..color = g);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(b.dx + u * 0.22, b.dy - u * 0.5, u * 0.28, u * 0.5), Radius.circular(u * 0.14)), p..color = g);
        break;
      case 4: // pine
        canvas.drawRect(Rect.fromLTWH(b.dx - u * 0.07, b.dy + u * 0.1, u * 0.14, u * 0.4), p..color = const Color(0xFF6B4423));
        for (int i = 0; i < 3; i++) {
          final y = b.dy - i * u * 0.38;
          final w = u * (0.62 - i * 0.14);
          final tri = Path()
            ..moveTo(b.dx, y - u * 0.5)
            ..lineTo(b.dx - w, y + u * 0.15)
            ..lineTo(b.dx + w, y + u * 0.15)
            ..close();
          canvas.drawPath(tri, p..color = Color.lerp(t.accent, const Color(0xFF3FAE6B), i * 0.3)!);
        }
        break;
      default: // stars
        final star = Path();
        for (int i = 0; i < 8; i++) {
          final r = i.isEven ? u * 0.5 : u * 0.14;
          final a = i * math.pi / 4 - math.pi / 2;
          final pt = Offset(b.dx + math.cos(a) * r, b.dy + math.sin(a) * r);
          if (i == 0) {
            star.moveTo(pt.dx, pt.dy);
          } else {
            star.lineTo(pt.dx, pt.dy);
          }
        }
        star.close();
        canvas.drawCircle(b, u * 0.6, Paint()..color = t.accent.o(0.18));
        canvas.drawPath(star, p..color = t.accent.o(0.9));
    }
  }

  @override
  bool shouldRepaint(covariant _SegmentPainter old) => old.level != level || old.width != width || old.scale != scale;
}
