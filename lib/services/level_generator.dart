import 'dart:math';
import '../models/cell.dart';
import '../models/patch.dart';
import '../models/level.dart';

class LevelGenerator {
  /// Deterministic generation based on level number.
  static Level generate(int levelNumber) {
    final random = Random(levelNumber);

    // Determine grid size and difficulty parameters from level ranges
    late int rows, cols;
    late double shapeIconChance; // probability a clue gets a shape constraint
    late int minArea, maxArea;

    if (levelNumber <= 100) {
      // Beginner
      final use5 = random.nextBool();
      rows = use5 ? 5 : 4;
      cols = use5 ? 5 : 4;
      shapeIconChance = 0.80;
      minArea = 2;
      maxArea = 8;
    } else if (levelNumber <= 1000) {
      // Medium
      rows = 6;
      cols = 6;
      shapeIconChance = 0.55;
      minArea = 2;
      maxArea = 10;
    } else if (levelNumber <= 5000) {
      // Hard
      final use8 = random.nextBool();
      rows = use8 ? 8 : 7;
      cols = use8 ? 8 : 7;
      shapeIconChance = 0.30;
      minArea = 3;
      maxArea = 12;
    } else {
      // Expert
      final use10 = random.nextBool();
      rows = use10 ? 10 : 9;
      cols = use10 ? 10 : 9;
      shapeIconChance = 0.12;
      minArea = 2;
      maxArea = 12;
    }

    // Create empty occupancy grid (false = free)
    final occupied = List.generate(rows, (_) => List.filled(cols, false));

    final List<_Rect> rects = [];
    final List<Patch> patches = [];
    int nextPatchId = 0;

    // Recursive partition
    void partition(int r0, int r1, int c0, int c1) {
      final h = r1 - r0 + 1;
      final w = c1 - c0 + 1;
      final area = h * w;

      if (area == 0) return;

      // Decide whether to place a single rectangle here or split further
      bool canPlace = area >= minArea && area <= maxArea;

      // Prefer placing when the region is small enough or randomly
      final forcePlace = area <= maxArea && (area <= 4 || random.nextDouble() < 0.55);

      if (canPlace && forcePlace) {
        // Place one rectangle covering the whole region
        final shape = _pickShape(w, h, shapeIconChance, random);
        final clueR = r0 + random.nextInt(h);
        final clueC = c0 + random.nextInt(w);
        final colorId = random.nextInt(5); // 5 pastel colors

        final rect = _Rect(r0, r1, c0, c1, area, shape, clueR, clueC, colorId);
        rects.add(rect);

        for (int r = r0; r <= r1; r++) {
          for (int c = c0; c <= c1; c++) {
            occupied[r][c] = true;
          }
        }

        patches.add(Patch(
          id: nextPatchId++,
          minRow: r0,
          maxRow: r1,
          minCol: c0,
          maxCol: c1,
          clueNumber: area,
          shape: shape,
          colorId: colorId,
          clueRow: clueR,
          clueCol: clueC,
        ));
        return;
      }

      // Split the region
      if (h == 1 && w == 1) {
        // Single cell left – allow 1x1 only if necessary (rare)
        final shape = ShapeConstraint.none;
        final colorId = random.nextInt(5);
        rects.add(_Rect(r0, r1, c0, c1, 1, shape, r0, c0, colorId));
        occupied[r0][c0] = true;
        patches.add(Patch(
          id: nextPatchId++,
          minRow: r0,
          maxRow: r1,
          minCol: c0,
          maxCol: c1,
          clueNumber: 1,
          shape: shape,
          colorId: colorId,
          clueRow: r0,
          clueCol: c0,
        ));
        return;
      }

      // Choose split direction
      final splitHorizontal = (h > 1 && (w == 1 || random.nextBool()));

      if (splitHorizontal) {
        // Split rows
        int split = r0 + random.nextInt(h - 1);
        // Try to keep resulting areas reasonable
        int attempts = 0;
        while (attempts < 8) {
          final a1 = (split - r0 + 1) * w;
          final a2 = (r1 - split) * w;
          if ((a1 >= minArea || a1 == 1) && (a2 >= minArea || a2 == 1) || attempts > 5) break;
          split = r0 + random.nextInt(h - 1);
          attempts++;
        }
        partition(r0, split, c0, c1);
        partition(split + 1, r1, c0, c1);
      } else {
        // Split cols
        int split = c0 + random.nextInt(w - 1);
        int attempts = 0;
        while (attempts < 8) {
          final a1 = h * (split - c0 + 1);
          final a2 = h * (c1 - split);
          if ((a1 >= minArea || a1 == 1) && (a2 >= minArea || a2 == 1) || attempts > 5) break;
          split = c0 + random.nextInt(w - 1);
          attempts++;
        }
        partition(r0, r1, c0, split);
        partition(r0, r1, split + 1, c1);
      }
    }

    // Start partitioning the whole board
    partition(0, rows - 1, 0, cols - 1);

    // Build the cell grid from the generated patches
    final grid = List.generate(rows, (r) {
      return List.generate(cols, (c) {
        return Cell(row: r, col: c);
      });
    });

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
    );
  }

  static ShapeConstraint _pickShape(int w, int h, double chance, Random random) {
    if (random.nextDouble() > chance) {
      return ShapeConstraint.none;
    }
    // Prefer a constraint that matches the actual rectangle when possible
    if (w == h) {
      return random.nextDouble() < 0.7 ? ShapeConstraint.square : ShapeConstraint.none;
    } else if (w > h) {
      return random.nextDouble() < 0.7 ? ShapeConstraint.wide : ShapeConstraint.none;
    } else {
      return random.nextDouble() < 0.7 ? ShapeConstraint.tall : ShapeConstraint.none;
    }
  }
}

class _Rect {
  final int r0, r1, c0, c1;
  final int area;
  final ShapeConstraint shape;
  final int clueR, clueC;
  final int colorId;

  _Rect(this.r0, this.r1, this.c0, this.c1, this.area, this.shape, this.clueR, this.clueC, this.colorId);
}
