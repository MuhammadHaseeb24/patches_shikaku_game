import 'cell.dart';
import 'patch.dart';

class Level {
  final int levelNumber;
  final int rows;
  final int cols;
  final List<List<Cell>> grid;
  final List<Patch> solutionPatches; // used for hints
  final int parSeconds; // time for 3 stars

  Level({
    required this.levelNumber,
    required this.rows,
    required this.cols,
    required this.grid,
    required this.solutionPatches,
    required this.parSeconds,
  });

  Cell cellAt(int r, int c) => grid[r][c];
}
