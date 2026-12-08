import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../providers/app_state.dart';
import '../services/audio_service.dart';
import '../widgets/animated_background.dart';
import '../widgets/chunky.dart';
import '../widgets/glass.dart';
import 'main_shell.dart';

class StyleScreen extends StatelessWidget {
  const StyleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = uiScale(context);
    const bgNames = ['Space grid', 'Aurora', 'Clean'];
    const depthNames = ['Soft', 'Normal', 'Deep'];

    Widget label(String t) => Padding(
          padding: EdgeInsets.only(top: 18 * s, bottom: 8 * s),
          child: Text(t.toUpperCase(), style: TextStyle(color: AppColors.btnPink, fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 12.5 * s)),
        );

    Widget chips(List<String> names, int selected, ValueChanged<int> onTap, Color color) => Row(
          children: List.generate(names.length, (i) {
            final on = i == selected;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i == names.length - 1 ? 0 : 8 * s),
                child: GestureDetector(
                  onTap: () {
                    AudioService.instance.sfx(Sfx.click);
                    onTap(i);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: EdgeInsets.symmetric(vertical: 12 * s),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: on ? color : Colors.white.o(0.08),
                      border: Border.all(color: on ? Colors.white.o(0.6) : Colors.white.o(0.15), width: 1.3),
                      boxShadow: on ? [BoxShadow(color: color.o(0.5), blurRadius: 14)] : null,
                    ),
                    child: Text(names[i], style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5 * s)),
                  ),
                ),
              ),
            );
          }),
        );

    return AnimatedBackground(
      top: SpaceColors.spaceTop,
      bottom: const Color(0xFF3A1760),
      accent: AppColors.btnPink,
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: EdgeInsets.fromLTRB(18 * s, 12 * s, 18 * s, navBarSpace(context) + 10),
              children: [
                GlowText('STYLE', size: 28 * s, color: AppColors.btnPink, letterSpacing: 6),
                label('Board skin'),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12 * s,
                  crossAxisSpacing: 12 * s,
                  childAspectRatio: 1.25,
                  children: List.generate(BoardSkin.all.length, (i) {
                    final sk = BoardSkin.all[i];
                    final on = app.skin == i;
                    return GestureDetector(
                      onTap: () {
                        AudioService.instance.sfx(Sfx.place);
                        app.setSkin(i);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: EdgeInsets.all(10 * s),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          color: Colors.white.o(on ? 0.14 : 0.06),
                          border: Border.all(color: on ? sk.edge : Colors.white.o(0.15), width: on ? 2.4 : 1.3),
                          boxShadow: on ? [BoxShadow(color: sk.edge.o(0.45), blurRadius: 18)] : null,
                        ),
                        child: Column(
                          children: [
                            Expanded(child: CustomPaint(painter: _SkinPreview(sk), size: Size.infinite)),
                            SizedBox(height: 6 * s),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (on) Icon(Icons.check_circle_rounded, color: sk.edge, size: 16 * s),
                                if (on) SizedBox(width: 4 * s),
                                Text(sk.name, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14 * s)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
                label('3D depth'),
                chips(depthNames, app.depth, app.setDepth, AppColors.btnBlue),
                label('Background'),
                chips(bgNames, app.bgStyle, app.setBgStyle, AppColors.btnPurple),
                SizedBox(height: 14 * s),
                GlassCard(
                  child: Row(
                    children: [
                      const Icon(Icons.auto_awesome_rounded, color: Color(0xFFFFC145)),
                      SizedBox(width: 10 * s),
                      Expanded(child: Text('Changes apply instantly in the next level you open.', style: TextStyle(color: Colors.white.o(0.75), fontWeight: FontWeight.w600, fontSize: 13 * s))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SkinPreview extends CustomPainter {
  final BoardSkin sk;
  _SkinPreview(this.sk);

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide * 0.98;
    final w = side * 1.25 > size.width ? size.width : side * 1.25;
    final h = w * 0.72;
    final ox = (size.width - w) / 2;
    final oy = (size.height - h) / 2;
    final board = RRect.fromRectAndRadius(Rect.fromLTWH(ox, oy, w, h), Radius.circular(h * 0.14));
    drawChunky(canvas, board, sk.slabTop, h * 0.1, gloss: false);
    final cs = (h - h * 0.12) / 3;
    final bx = ox + (w - cs * 4) / 2;
    final by = oy + h * 0.06;
    for (int r = 0; r < 3; r++) {
      for (int c = 0; c < 4; c++) {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bx + c * cs, by + r * cs, cs, cs).deflate(cs * 0.05), Radius.circular(cs * 0.18)), Paint()..color = (r + c) % 2 == 0 ? sk.tileA : sk.tileB);
      }
    }
    void block(int r0, int c0, int r1, int c1, int ci) {
      final rect = Rect.fromLTRB(bx + c0 * cs, by + r0 * cs, bx + (c1 + 1) * cs, by + (r1 + 1) * cs).deflate(cs * 0.08);
      final rr = RRect.fromRectAndRadius(rect, Radius.circular(cs * 0.24));
      if (sk.glow) {
        canvas.drawRRect(rr, Paint()..color = AppColors.blocks[ci].o(0.5)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      }
      drawChunky(canvas, rr.shift(Offset(0, -cs * 0.08)), AppColors.blocks[ci], cs * 0.14);
    }
    block(0, 0, 1, 1, 3);
    block(0, 2, 2, 2, 0);
    block(2, 0, 2, 1, 2);
    block(0, 3, 2, 3, 4);
  }

  @override
  bool shouldRepaint(covariant _SkinPreview old) => old.sk != sk;
}
