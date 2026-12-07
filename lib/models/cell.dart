enum ShapeConstraint {
  none,   // freeform
  square, // W == H
  wide,   // W > H
  tall,   // H > W
}

class Cell {
  final int row;
  final int col;
  int? clueNumber;          // null if empty
  ShapeConstraint shape;
  int? patchId;             // which patch currently covers this cell
  int colorId;              // pastel color index for the clue/patch

  Cell({
    required this.row,
    required this.col,
    this.clueNumber,
    this.shape = ShapeConstraint.none,
    this.patchId,
    this.colorId = 0,
  });

  bool get hasClue => clueNumber != null;

  Cell copyWith({
    int? clueNumber,
    ShapeConstraint? shape,
    int? patchId,
    int? colorId,
    bool clearPatch = false,
  }) {
    return Cell(
      row: row,
      col: col,
      clueNumber: clueNumber ?? this.clueNumber,
      shape: shape ?? this.shape,
      patchId: clearPatch ? null : (patchId ?? this.patchId),
      colorId: colorId ?? this.colorId,
    );
  }
}
