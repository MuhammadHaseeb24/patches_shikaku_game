import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/cell.dart';
import '../models/patch.dart';
import '../providers/app_state.dart';
import '../providers/game_provider.dart';
import 'chunky.dart';

/// Geometry + 3D projection of the board (perspective camera tilted over a
/// flat board). Used both for painting and for turning touches back into
/// board cells.
class BoardGeo {
  final Size size;
  final int rows, cols;
  late final double cell, w, h, tilt, dist;
  late final Matrix4 pre;
  late final List<double> _inv; // inverse homography of the z = 0 plane

  BoardGeo(this.size, this.rows, this.cols, double tiltValue) {
    tilt = tiltValue;
    final cw = size.width * 0.86 / cols;
    final ch = size.height * 0.88 / (rows * math.cos(tilt) * 1.0 + 0.02);
    cell = math.min(cw, ch);
    w = cell * cols;
    h = cell * rows;
    dist = math.max(w, h) * 2.6;
    final persp = Matrix4.identity()..setEntry(3, 2, 1 / dist);
    pre = Matrix4.translationValues(size.width / 2, size.height / 2, 0) * persp * Matrix4.rotationX(-tilt);

    final s = at(0).storage; // column-major
    final a = s[0], b = s[4], c = s[12];
    final d = s[1], e = s[5], f = s[13];
    final g = s[3], hh = s[7], i = s[15];
    final det = a * (e * i - f * hh) - b * (d * i - f * g) + c * (d * hh - e * g);
    final k = det == 0 ? 0.0 : 1.0 / det;
    _inv = [
      (e * i - f * hh) * k, (c * hh - b * i) * k, (b * f - c * e) * k,
      (f * g - d * i) * k, (a * i - c * g) * k, (c * d - a * f) * k,
      (d * hh - e * g) * k, (b * g - a * hh) * k, (a * e - b * d) * k,
    ];
  }

  /// Transform that puts board-plane coordinates (0..w, 0..h) at height [z]
  /// above the board (negative z = towards the camera).
  Matrix4 at(double z) => pre * Matrix4.translationValues(-w / 2, -h / 2, z);

  /// Screen point → board cell, or null if outside (unless [clamp]).
  (int, int)? cellAt(Offset p, {bool clamp = false}) {
    final X = _inv[0] * p.dx + _inv[1] * p.dy + _inv[2];
    final Y = _inv[3] * p.dx + _inv[4] * p.dy + _inv[5];
    final W = _inv[6] * p.dx + _inv[7] * p.dy + _inv[8];
    if (W == 0) return null;
    final x = X / W;
    final y = Y / W;
    var c = (x / cell).floor();
    var r = (y / cell).floor();
    if (clamp) {
      c = cli(c, 0, cols - 1);
      r = cli(r, 0, rows - 1);
    } else if (r < 0 || r >= rows || c < 0 || c >= cols) {
      return null;
    }
    return (r, c);
  }
}

class PuzzleBoard extends StatefulWidget {
  const PuzzleBoard({super.key});

  @override
  State<PuzzleBoard> createState() => _PuzzleBoardState();
}

class _PuzzleBoardState extends State<PuzzleBoard> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  int? _pointer;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((_) => _frame.value++)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final app = context.watch<AppState>();
    final level = game.level;
    if (level == null) return const SizedBox.shrink();
    final skin = BoardSkin.all[app.skin % BoardSkin.all.length];

    return LayoutBuilder(builder: (context, c) {
      final geo = BoardGeo(Size(c.maxWidth, c.maxHeight), level.rows, level.cols, app.tilt);
      return Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) {
          if (_pointer != null) return;
          final cell = geo.cellAt(e.localPosition);
          if (cell != null) {
            _pointer = e.pointer;
            game.startDrag(cell.$1, cell.$2);
          }
        },
        onPointerMove: (e) {
          if (e.pointer != _pointer) return;
          final cell = geo.cellAt(e.localPosition, clamp: true);
          if (cell != null) game.updateDrag(cell.$1, cell.$2);
        },
        onPointerUp: (e) {
          if (e.pointer != _pointer) return;
          _pointer = null;
          game.endDrag();
        },
        onPointerCancel: (e) {
          if (e.pointer != _pointer) return;
          _pointer = null;
          game.cancelDrag();
        },
        child: SizedBox.expand(
          child: CustomPaint(painter: _BoardPainter(game, geo, skin, app.showSize, Listenable.merge([game, _frame]))),
        ),
      );
    });
  }
}

class _BoardPainter extends CustomPainter {
  final GameProvider game;
  final BoardGeo geo;
  final BoardSkin skin;
  final bool showSize;

  _BoardPainter(this.game, this.geo, this.skin, this.showSize, Listenable repaint) : super(repaint: repaint);

  void _z(Canvas canvas, double z, void Function() draw) {
    canvas.save();
    canvas.transform(geo.at(z).storage);
    draw();
    canvas.restore();
  }

  void _text(Canvas canvas, String s, Offset center, double size, Color color, {FontWeight weight = FontWeight.w900}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(color: color, fontSize: size, fontWeight: weight, height: 1.0)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final level = game.level;
    if (level == null) return;
    final cs = geo.cell;
    final rows = geo.rows, cols = geo.cols;
    final now = DateTime.now().millisecondsSinceEpoch;
    final slab = cs * 0.34;
    final depth = cs * 0.26;
    final pad = cs * 0.2;
    final boardRect = Rect.fromLTWH(0, 0, geo.w, geo.h).inflate(pad);
    final slabR = RRect.fromRectAndRadius(boardRect, Radius.circular(cs * 0.45));

    // ground shadow
    _z(canvas, slab + cs * 0.3, () {
      canvas.drawRRect(
        slabR.inflate(cs * 0.1),
        Paint()
          ..color = Colors.black.o(0.28)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, cs * 0.35),
      );
    });

    // slab body (extruded away from the camera)
    const n = 7;
    for (int k = n; k >= 1; k--) {
      final col = Color.lerp(skin.sideA, skin.sideB, k / n)!;
      _z(canvas, slab * k / n, () => canvas.drawRRect(slabR, Paint()..color = col));
    }

    // top face with tiles
    _z(canvas, 0, () {
      canvas.drawRRect(slabR, Paint()..color = skin.slabTop);
      if (skin.glow) {
        canvas.drawRRect(
          slabR,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = cs * 0.12
            ..color = skin.edge.o(0.55)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, cs * 0.12),
        );
        canvas.drawRRect(
          slabR,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = cs * 0.035
            ..color = skin.edge,
        );
      }
      for (int r = 0; r < rows; r++) {
        for (int c = 0; c < cols; c++) {
          final tile = RRect.fromRectAndRadius(
            Rect.fromLTWH(c * cs, r * cs, cs, cs).deflate(cs * 0.05),
            Radius.circular(cs * 0.18),
          );
          canvas.drawRRect(tile, Paint()..color = (r + c) % 2 == 0 ? skin.tileA : skin.tileB);
        }
      }
    });

    // clue tokens that are not covered yet (sit on the floor)
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final cell = game.grid[r][c];
        if (cell.hasClue && cell.patchId == null) _token(canvas, cell, -cs * 0.04, cs);
      }
    }

    // patches, far rows first so nearer ones overlap them correctly
    final patches = game.activePatches.values.toList()
      ..sort((a, b) {
        final m = a.maxRow.compareTo(b.maxRow);
        return m != 0 ? m : a.minRow.compareTo(b.minRow);
      });

    final celebrating = game.isComplete;
    final ct = celebrating ? (now - game.celebrateMs) / 1000.0 : 0.0;

    for (final p in patches) {
      double lift = 0;
      final age = (now - p.createdMs) / 520.0;
      if (age < 1) lift += cs * 1.3 * (1 - Curves.bounceOut.transform(cl(age, 0.0, 1.0)));
      if (celebrating && ct < 4) {
        final wave = math.sin(ct * 7 - (p.minRow + p.minCol) * 0.55) * 0.5 + 0.5;
        lift += wave * cs * 0.35 * (1 - ct / 4);
      }
      _patch(canvas, p, lift, depth, cs);
      final cell = game.grid[p.clueRow][p.clueCol];
      _token(canvas, cell, -(lift + depth + cs * 0.02), cs);
    }

    // live selection
    final sel = game.currentSelection();
    if (game.isDragging && sel != null) _selection(canvas, sel, cs);

    // rejected selection flash
    final rp = (now - game.rejectMs) / 500.0;
    if (game.rejectMs > 0 && rp >= 0 && rp < 1) {
      final shake = math.sin(rp * 30) * cs * 0.07 * (1 - rp);
      _z(canvas, -cs * 0.1, () {
        final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(game.rejectMinC * cs + shake, game.rejectMinR * cs,
                  (game.rejectMaxC - game.rejectMinC + 1) * cs, (game.rejectMaxR - game.rejectMinR + 1) * cs)
              .deflate(cs * 0.07),
          Radius.circular(cs * 0.25),
        );
        canvas.drawRRect(r, Paint()..color = const Color(0xFFFF4D4D).o(0.4 * (1 - rp)));
        canvas.drawRRect(
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = cs * 0.07
            ..color = const Color(0xFFFF4D4D).o(1 - rp),
        );
      });
    }
  }

  void _patch(Canvas canvas, Patch p, double lift, double depth, double cs) {
    final base = AppColors.blocks[p.colorId % 5];
    final inset = cs * 0.07;
    final rect = Rect.fromLTWH(p.minCol * cs, p.minRow * cs, p.width * cs, p.height * cs).deflate(inset);
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(cs * 0.26));

    if (skin.glow) {
      _z(canvas, 0, () {
        canvas.drawRRect(
          rr.inflate(cs * 0.04),
          Paint()
            ..color = base.o(0.5)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, cs * 0.16),
        );
      });
    }
    if (lift > 0.5) {
      _z(canvas, 0, () {
        canvas.drawRRect(
          rr,
          Paint()
            ..color = Colors.black.o(cl(0.22 * lift / cs, 0.05, 0.3))
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, cs * 0.18),
        );
      });
    } else {
      _z(canvas, 0, () => canvas.drawRRect(rr.shift(Offset(0, cs * 0.03)), Paint()..color = Colors.black.o(0.14)));
    }

    const n = 6;
    for (int k = 0; k < n; k++) {
      final side = Color.lerp(base.darken(0.28), base.darken(0.14), k / n)!;
      _z(canvas, -(lift + depth * k / n), () => canvas.drawRRect(rr, Paint()..color = side));
    }
    _z(canvas, -(lift + depth), () {
      canvas.drawRRect(
        rr,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [base.lighten(0.1), base],
          ).createShader(rect),
      );
      canvas.drawRRect(
        rr.deflate(cs * 0.05),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = cs * 0.045
          ..color = Colors.white.o(0.35),
      );
    });
  }

  void _token(Canvas canvas, Cell cell, double z, double cs) {
    _z(canvas, z, () {
      final cx = (cell.col + 0.5) * cs;
      final cy = (cell.row + 0.5) * cs;
      final r = cs * 0.33;
      final color = AppColors.blocks[cell.colorId % 5];
      canvas.drawCircle(Offset(cx, cy + cs * 0.035), r, Paint()..color = Colors.black.o(0.2));
      canvas.drawCircle(Offset(cx, cy), r, Paint()..color = Colors.white);
      canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = cs * 0.05
          ..color = color.darken(0.04),
      );
      final hasShape = cell.shape != ShapeConstraint.none;
      _text(canvas, '${cell.clueNumber}', Offset(cx, cy - (hasShape ? cs * 0.07 : 0)), cs * 0.34, color.darken(0.25));
      if (hasShape) {
        drawShapeIcon(canvas, cell.shape, Offset(cx, cy + cs * 0.19), cs * 0.1, color.darken(0.2));
      }
    });
  }

  void _selection(Canvas canvas, SelectionEval s, double cs) {
    final clueColor = s.clue == null ? AppColors.btnBlue : AppColors.blocks[s.clue!.colorId % 5];
    final Color fill;
    final Color border;
    if (s.valid) {
      fill = clueColor.o(0.75);
      border = clueColor.darken(0.2);
    } else if (s.clueCount == 1) {
      fill = AppColors.btnOrange.o(0.3);
      border = AppColors.btnOrange;
    } else {
      fill = AppColors.btnBlue.o(0.25);
      border = AppColors.btnBlue;
    }
    final rect = Rect.fromLTWH(s.minC * cs, s.minR * cs, s.width * cs, s.height * cs).deflate(cs * 0.07);
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(cs * 0.26));
    _z(canvas, -cs * 0.2, () {
      if (s.valid) {
        canvas.drawRRect(
          rr,
          Paint()
            ..color = clueColor.o(0.6)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, cs * 0.2),
        );
      }
      canvas.drawRRect(rr, Paint()..color = fill);
      canvas.drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = cs * 0.08
          ..color = border,
      );
    });
    if (showSize && s.area > 1) {
      _z(canvas, -cs * 0.55, () {
        final c = rect.center;
        final label = '${s.width}×${s.height} = ${s.area}';
        final tp = TextPainter(
          text: TextSpan(text: label, style: TextStyle(color: Colors.white, fontSize: cs * 0.28, fontWeight: FontWeight.w800)),
          textDirection: TextDirection.ltr,
        )..layout();
        final pill = RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: tp.width + cs * 0.4, height: tp.height + cs * 0.22),
          Radius.circular(cs * 0.3),
        );
        canvas.drawRRect(pill, Paint()..color = (s.valid ? AppColors.btnGreen : AppColors.ink).o(0.92));
        tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
      });
    }
  }

  @override
  bool shouldRepaint(covariant _BoardPainter old) => true;
}
