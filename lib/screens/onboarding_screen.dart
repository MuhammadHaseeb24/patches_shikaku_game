import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../models/cell.dart';
import '../providers/app_state.dart';
import '../widgets/animated_background.dart';
import '../widgets/chunky.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  final bool replay;
  const OnboardingScreen({super.key, this.replay = false});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pc = PageController();
  int _page = 0;

  static const _titles = ['Drag to draw blocks', 'Match the numbers', 'Climb 10,000 levels'];
  static const _bodies = [
    'Press on a square and drag to any side – up, down, left or right. Let go and the block snaps into place if it is correct.',
    'Every block must hold exactly one number, and its area must equal that number. A small icon tells you if it must be a square, wide or tall.',
    'Fill the whole board to finish a level. Any correct arrangement wins. Earn stars and follow the road through six colourful worlds!',
  ];

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _finish() {
    final app = context.read<AppState>();
    app.finishOnboarding();
    if (widget.replay) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(fadeRoute(const HomeScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = uiScale(context);
    final theme = WorldTheme.all[_page];
    final last = _page == 2;
    return Scaffold(
      body: AnimatedBackground(
        top: theme.bg,
        bottom: theme.bg2,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 12, 0),
                      child: TextButton(
                        onPressed: _finish,
                        child: Text(widget.replay ? 'Close' : 'Skip', style: TextStyle(color: theme.dark ? Colors.white : AppColors.ink, fontWeight: FontWeight.w800, fontSize: 15 * s)),
                      ),
                    ),
                  ),
                  Expanded(
                    child: PageView(
                      controller: _pc,
                      onPageChanged: (i) => setState(() => _page = i),
                      children: [
                        _Page(title: _titles[0], body: _bodies[0], illustration: const _DragDemo()),
                        _Page(title: _titles[1], body: _bodies[1], illustration: const _ClueDemo()),
                        _Page(title: _titles[2], body: _bodies[2], illustration: const _RoadDemo()),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(3, (i) {
                      final on = i == _page;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: on ? 26 : 10,
                        height: 10,
                        decoration: BoxDecoration(color: on ? Colors.white : Colors.white.o(0.5), borderRadius: BorderRadius.circular(5)),
                      );
                    }),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(28 * s, 16 * s, 28 * s, 22 * s),
                    child: ChunkyButton(
                      width: double.infinity,
                      height: 56 * s,
                      color: last ? AppColors.btnGreen : AppColors.btnBlue,
                      onTap: () {
                        if (last) {
                          _finish();
                        } else {
                          _pc.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
                        }
                      },
                      child: ButtonLabel(last ? "LET'S PLAY" : 'NEXT', icon: last ? Icons.play_arrow_rounded : Icons.arrow_forward_rounded, size: 19 * s),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  final String title;
  final String body;
  final Widget illustration;
  const _Page({required this.title, required this.body, required this.illustration});

  @override
  Widget build(BuildContext context) {
    final s = uiScale(context);
    return LayoutBuilder(builder: (context, c) {
      final illH = math.min(300.0, c.maxHeight * 0.5);
      return SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 24 * s),
        child: Column(
          children: [
            SizedBox(height: illH, width: double.infinity, child: illustration),
            SizedBox(height: 14 * s),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(20 * s),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                boxShadow: [BoxShadow(color: Colors.black.o(0.12), blurRadius: 18, offset: const Offset(0, 8))],
              ),
              child: Column(
                children: [
                  Text(title, textAlign: TextAlign.center, style: TextStyle(fontSize: 24 * s, fontWeight: FontWeight.w900, color: AppColors.ink)),
                  SizedBox(height: 8 * s),
                  Text(body, textAlign: TextAlign.center, style: TextStyle(fontSize: 15 * s, height: 1.4, color: Colors.grey.shade700, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}

// ───────────────────────── page 1: drag demo ─────────────────────────

class _DB {
  final int r0, c0, r1, c1, num, clueR, clueC, color;
  const _DB(this.r0, this.c0, this.r1, this.c1, this.num, this.clueR, this.clueC, this.color);
}

const _demoBlocks = [
  _DB(0, 0, 1, 1, 4, 0, 0, 3), // drag top-left → bottom-right
  _DB(0, 2, 2, 2, 3, 1, 2, 0), // top → bottom
  _DB(2, 3, 0, 3, 3, 2, 3, 2), // bottom → top (reverse!)
  _DB(2, 1, 2, 0, 2, 2, 1, 1), // right → left (reverse!)
];

class _DragDemo extends StatefulWidget {
  const _DragDemo();

  @override
  State<_DragDemo> createState() => _DragDemoState();
}

class _DragDemoState extends State<_DragDemo> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 6500))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _DragPainter(_c), size: Size.infinite);
}

class _DragPainter extends CustomPainter {
  final Animation<double> t;
  _DragPainter(this.t) : super(repaint: t);

  @override
  void paint(Canvas canvas, Size size) {
    const rows = 3, cols = 4;
    final cs = math.min(size.width * 0.88 / cols, size.height * 0.8 / rows);
    final ox = (size.width - cols * cs) / 2;
    final oy = (size.height - rows * cs) / 2 - cs * 0.1;
    final v = t.value;

    final boardRR = RRect.fromRectAndRadius(Rect.fromLTWH(ox, oy, cols * cs, rows * cs).inflate(cs * 0.18), Radius.circular(cs * 0.4));
    drawChunky(canvas, boardRR, Colors.white, cs * 0.2, gloss: false);
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(ox + c * cs, oy + r * cs, cs, cs).deflate(cs * 0.05), Radius.circular(cs * 0.18)),
          Paint()..color = (r + c) % 2 == 0 ? const Color(0xFFF1F3FF) : const Color(0xFFE6EAFA),
        );
      }
    }

    Rect cellsRect(int r0, int c0, int r1, int c1) {
      final a = math.min(r0, r1), b = math.max(r0, r1), c = math.min(c0, c1), d = math.max(c0, c1);
      return Rect.fromLTRB(ox + c * cs, oy + a * cs, ox + (d + 1) * cs, oy + (b + 1) * cs).deflate(cs * 0.07);
    }

    Offset? finger;
    for (int i = 0; i < _demoBlocks.length; i++) {
      final b = _demoBlocks[i];
      final local = (v - i * 0.2) / 0.2;
      if (local < 0) continue;
      final color = AppColors.blocks[b.color];
      if (local >= 0.7) {
        final pu = local >= 1 ? 1.0 : (local - 0.7) / 0.3;
        final lift = (1 - Curves.bounceOut.transform(pu)) * cs * 0.5;
        final rect = cellsRect(b.r0, b.c0, b.r1, b.c1).shift(Offset(0, -lift));
        drawChunky(canvas, RRect.fromRectAndRadius(rect, Radius.circular(cs * 0.26)), color, cs * 0.16);
      } else {
        final u = Curves.easeInOut.transform(local / 0.7);
        final rr = b.r0 + (b.r1 - b.r0) * u;
        final cc = b.c0 + (b.c1 - b.c0) * u;
        final rect = cellsRect(b.r0, b.c0, rr.round(), cc.round());
        final rrect = RRect.fromRectAndRadius(rect, Radius.circular(cs * 0.26));
        canvas.drawRRect(rrect, Paint()..color = color.o(0.55));
        canvas.drawRRect(
          rrect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = cs * 0.07
            ..color = color.darken(0.1),
        );
        finger = Offset(ox + (cc + 0.5) * cs, oy + (rr + 0.5) * cs);
      }
    }

    for (final b in _demoBlocks) {
      final c = Offset(ox + (b.clueC + 0.5) * cs, oy + (b.clueR + 0.5) * cs);
      final col = AppColors.blocks[b.color];
      canvas.drawCircle(c + Offset(0, cs * 0.03), cs * 0.3, Paint()..color = Colors.black.o(0.18));
      canvas.drawCircle(c, cs * 0.3, Paint()..color = Colors.white);
      canvas.drawCircle(
        c,
        cs * 0.3,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = cs * 0.05
          ..color = col,
      );
      final tp = TextPainter(
        text: TextSpan(text: '${b.num}', style: TextStyle(color: col.darken(0.25), fontSize: cs * 0.34, fontWeight: FontWeight.w900)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    }

    if (finger != null) {
      canvas.drawCircle(finger + Offset(0, cs * 0.06), cs * 0.3, Paint()..color = Colors.black.o(0.25));
      canvas.drawCircle(finger, cs * 0.28, Paint()..color = Colors.white.o(0.92));
      canvas.drawCircle(
        finger,
        cs * 0.28,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = cs * 0.05
          ..color = AppColors.ink.o(0.4),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DragPainter old) => false;
}

// ───────────────────────── page 2: clue demo ─────────────────────────

class _ClueDemo extends StatelessWidget {
  const _ClueDemo();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 14,
        runSpacing: 6,
        children: const [
          Floating(amplitude: 4, child: _ClueCard(6, ShapeConstraint.none, 0, 'Area = 6')),
          Floating(amplitude: 6, child: _ClueCard(4, ShapeConstraint.square, 3, 'Square')),
          Floating(amplitude: 5, child: _ClueCard(6, ShapeConstraint.wide, 2, 'Wide')),
          Floating(amplitude: 7, child: _ClueCard(6, ShapeConstraint.tall, 4, 'Tall')),
        ],
      ),
    );
  }
}

class _ClueCard extends StatelessWidget {
  final int number;
  final ShapeConstraint shape;
  final int color;
  final String caption;
  const _ClueCard(this.number, this.shape, this.color, this.caption);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 92, height: 92, child: CustomPaint(painter: _ClueCardPainter(number, shape, color))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(color: Colors.white.o(0.85), borderRadius: BorderRadius.circular(12)),
          child: Text(caption, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.ink)),
        ),
      ],
    );
  }
}

class _ClueCardPainter extends CustomPainter {
  final int number;
  final ShapeConstraint shape;
  final int color;
  _ClueCardPainter(this.number, this.shape, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    double w = 66, h = 54;
    if (shape == ShapeConstraint.square) {
      w = 58;
      h = 58;
    } else if (shape == ShapeConstraint.wide) {
      w = 82;
      h = 48;
    } else if (shape == ShapeConstraint.tall) {
      w = 48;
      h = 82;
    }
    final center = Offset(size.width / 2, size.height / 2 - 4);
    final col = AppColors.blocks[color];
    drawChunky(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: center, width: w, height: h), const Radius.circular(14)), col, 7);
    canvas.drawCircle(center + const Offset(0, 1.5), 20, Paint()..color = Colors.black.o(0.15));
    canvas.drawCircle(center, 20, Paint()..color = Colors.white);
    canvas.drawCircle(
      center,
      20,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = col,
    );
    final has = shape != ShapeConstraint.none;
    final tp = TextPainter(
      text: TextSpan(text: '$number', style: TextStyle(color: col.darken(0.25), fontSize: 21, fontWeight: FontWeight.w900)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2 + (has ? 4 : 0)));
    if (has) drawShapeIcon(canvas, shape, center + const Offset(0, 11), 5, col.darken(0.2));
  }

  @override
  bool shouldRepaint(covariant _ClueCardPainter old) => false;
}

// ───────────────────────── page 3: road demo ─────────────────────────

class _RoadDemo extends StatefulWidget {
  const _RoadDemo();

  @override
  State<_RoadDemo> createState() => _RoadDemoState();
}

class _RoadDemoState extends State<_RoadDemo> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _RoadPainter(_c), size: Size.infinite);
}

class _RoadPainter extends CustomPainter {
  final Animation<double> t;
  _RoadPainter(this.t) : super(repaint: t);

  @override
  void paint(Canvas canvas, Size size) {
    const n = 5;
    final pts = <Offset>[];
    for (int i = 0; i < n; i++) {
      final x = size.width * (0.5 + 0.26 * math.sin(i * 1.5 + 0.3));
      final y = size.height * (0.88 - i * 0.19);
      pts.add(Offset(x, y));
    }
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, stroke..strokeWidth = 34..color = Colors.black.o(0.2));
    canvas.drawPath(path, stroke..strokeWidth = 30..color = const Color(0xFFFFF3C4));

    final pulse = (math.sin(t.value * math.pi * 2) + 1) / 2;
    for (int i = 0; i < n; i++) {
      final p = pts[i];
      final done = i < 3, current = i == 3;
      final col = done ? AppColors.btnGreen : (current ? AppColors.btnOrange : AppColors.btnGrey);
      final r = 26.0 + (current ? pulse * 3 : 0);
      if (current) canvas.drawCircle(p, r + 8 + pulse * 6, Paint()..color = AppColors.btnOrange.o(0.25));
      canvas.drawCircle(p + const Offset(0, 5), r, Paint()..color = col.darken(0.2));
      canvas.drawCircle(p, r, Paint()..color = col);
      final tp = TextPainter(
        text: TextSpan(text: '${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
      if (done) {
        final st = TextPainter(
          text: const TextSpan(text: '★★★', style: TextStyle(color: Color(0xFFFFC145), fontSize: 13, fontWeight: FontWeight.w900)),
          textDirection: TextDirection.ltr,
        )..layout();
        st.paint(canvas, p + Offset(-st.width / 2, r + 4));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RoadPainter old) => false;
}
