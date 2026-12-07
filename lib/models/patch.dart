import 'cell.dart';

class Patch {
  final int id;
  final int minRow;
  final int maxRow;
  final int minCol;
  final int maxCol;
  final int clueNumber;
  final ShapeConstraint shape;
  final int colorId;
  final int clueRow;
  final int clueCol;

  Patch({
    required this.id,
    required this.minRow,
    required this.maxRow,
    required this.minCol,
    required this.maxCol,
    required this.clueNumber,
    required this.shape,
    required this.colorId,
    required this.clueRow,
    required this.clueCol,
  });

  int get width => maxCol - minCol + 1;
  int get height => maxRow - minRow + 1;
  int get area => width * height;

  bool contains(int row, int col) {
    return row >= minRow && row <= maxRow && col >= minCol && col <= maxCol;
  }

  bool isValidShape() {
    switch (shape) {
      case ShapeConstraint.square:
        return width == height;
      case ShapeConstraint.wide:
        return width > height;
      case ShapeConstraint.tall:
        return height > width;
      case ShapeConstraint.none:
        return true;
    }
  }

  bool isValid() {
    return area == clueNumber && isValidShape();
  }
}
