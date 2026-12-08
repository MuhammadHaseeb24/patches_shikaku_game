import 'package:flutter_test/flutter_test.dart';
import 'package:patches_game/core/constants.dart';
import 'package:patches_game/services/level_generator.dart';

void main() {
  test('every level is a valid, fully tiled, solvable puzzle', () {
    for (int n = 1; n <= kMaxLevel; n++) {
      final lv = LevelGenerator.generate(n);
      final seen = List.generate(lv.rows, (_) => List.filled(lv.cols, 0));
      for (final p in lv.solutionPatches) {
        expect(p.isValid(), true, reason: 'level $n patch invalid');
        int clues = 0;
        for (int r = p.minRow; r <= p.maxRow; r++) {
          for (int c = p.minCol; c <= p.maxCol; c++) {
            seen[r][c]++;
            if (lv.grid[r][c].hasClue) clues++;
          }
        }
        expect(clues, 1, reason: 'level $n patch must hold exactly one clue');
      }
      for (final row in seen) {
        for (final v in row) {
          expect(v, 1, reason: 'level $n cell not covered exactly once');
        }
      }
    }
  });

  test('generation is deterministic', () {
    final a = LevelGenerator.generate(777);
    final b = LevelGenerator.generate(777);
    expect(a.rows, b.rows);
    expect(a.solutionPatches.length, b.solutionPatches.length);
  });
}
