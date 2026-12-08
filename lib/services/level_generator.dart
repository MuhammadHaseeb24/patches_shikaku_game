import 'dart:math';
import '../models/cell.dart';
import '../models/level.dart';
import '../models/patch.dart';

class _Cfg {
  final List<List<int>> sizes; // [rows, cols]
  final int maxArea;
  final double shapeChance;
  const _Cfg(this.sizes, this.maxArea, this.shapeChance);
}

class LevelGenerator {
  static String difficulty(int n) {
    if (n <= 100) return 'Easy';
    if (n <= 800) return 'Medium';
    if (n <= 3500) return 'Hard';
    if (n <= 8500) return 'Expert';
    return 'Master';
  }

  static _Cfg _cfgFor(int n) {
    if (n <= 30) return const _Cfg([[4, 4]], 6, 0.90);
    if (n <= 100) return const _Cfg([[5, 4], [5, 5]], 7, 0.85);
    if (n <= 300) return const _Cfg([[6, 5], [6, 6]], 8, 0.75);
    if (n <= 800) return const _Cfg([[6, 6], [7, 6]], 9, 0.65);
    if (n <= 1800) return const _Cfg([[7, 6], [7, 7], [8, 6]], 10, 0.55);
    if (n <= 3500) return const _Cfg([[8, 7], [8, 8]], 11, 0.45);
    if (n <= 6000) return const _Cfg([[9, 7], [9, 8], [8, 8]], 12, 0.35);
    if (n <= 8500) return const _Cfg([[9, 9], [10, 8]], 12, 0.25);
    return const _Cfg([[10, 9], [10, 10], [11, 9]], 14, 0.15);
  }

  /// Deterministic generation: the same level number always gives the same
  /// puzzle, and every puzzle is guaranteed solvable (it is built from a
  /// real tiling of the board).
  static Level generate(int levelNumber) {
    final rnd = Random(levelNumber * 7919 + 17);
    final cfg = _cfgFor(levelNumber);
    final size = cfg.sizes[rnd.nextInt(cfg.sizes.length)];
    final rows = size[0];
    final cols = size[1];

    final occupied = List.generate(rows, (_) => List<bool>.filled(cols, false));
    final patches = <Patch>[];
    var nextId = 0;

    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (occupied[r][c]) continue;

        final cands = <List<int>>[];
        final all = <List<int>>[];
        int limitW = cols - c;
        for (int h = 1; r + h <= rows; h++) {
          int run = 0;
          while (c + run < cols && !occupied[r + h - 1][c + run]) {
            run++;
          }
          if (run < limitW) limitW = run;
          if (limitW == 0) break;
          for (int w = 1; w <= limitW; w++) {
            final area = w * h;
            if (area > cfg.maxArea) break;
            all.add([w, h]);
            if (area >= 2) cands.add([w, h]);
          }
        }

        final pool = cands.isNotEmpty ? cands : all;
        final pick = _pick(pool, rnd);
        final w = pick[0];
        final h = pick[1];

        for (int rr = r; rr < r + h; rr++) {
          for (int cc = c; cc < c + w; cc++) {
            occupied[rr][cc] = true;
          }
        }

        final area = w * h;
        var shape = ShapeConstraint.none;
        if (area > 1 && rnd.nextDouble() < cfg.shapeChance) {
          shape = w == h
              ? ShapeConstraint.square
              : (w > h ? ShapeConstraint.wide : ShapeConstraint.tall);
        }

        patches.add(Patch(
          id: nextId++,
          minRow: r,
          maxRow: r + h - 1,
          minCol: c,
          maxCol: c + w - 1,
          clueNumber: area,
          shape: shape,
          colorId: rnd.nextInt(5),
          clueRow: r + rnd.nextInt(h),
          clueCol: c + rnd.nextInt(w),
        ));
      }
    }

    final grid = List.generate(rows, (r) => List.generate(cols, (c) => Cell(row: r, col: c)));
    for (final p in patches) {
      final cell = grid[p.clueRow][p.clueCol];
      cell.clueNumber = p.clueNumber;
      cell.shape = p.shape;
      cell.colorId = p.colorId;
    }

    return Level(
      levelNumber: levelNumber,
      rows: rows,
      cols: cols,
      grid: grid,
      solutionPatches: patches,
      parSeconds: rows * cols * 3,
    );
  }

  static List<int> _pick(List<List<int>> pool, Random rnd) {
    final weights = <double>[];
    double total = 0;
    for (final p in pool) {
      final w = p[0];
      final h = p[1];
      double wt = 1.0;
      final ratio = max(w, h) / min(w, h);
      if (ratio >= 4) {
        wt *= 0.35;
      } else if (ratio >= 3) {
        wt *= 0.7;
      }
      if (w * h == 1) wt *= 0.2;
      weights.add(wt);
      total += wt;
    }
    var x = rnd.nextDouble() * total;
    for (int i = 0; i < pool.length; i++) {
      x -= weights[i];
      if (x <= 0) return pool[i];
    }
    return pool.last;
  }
}
