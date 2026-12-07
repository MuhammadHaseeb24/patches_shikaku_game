import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/game_provider.dart';
import '../models/cell.dart';

class PuzzleBoard extends StatefulWidget {
  const PuzzleBoard({super.key});

  @override
  State<PuzzleBoard> createState() => _PuzzleBoardState();
}

class _PuzzleBoardState extends State<PuzzleBoard> {
  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(
      builder: (context, game, _) {
        if (game.level == null) {
          return const Center(child: CircularProgressIndicator());
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.biggest;
            // Leave a little padding
            final available = size.shortestSide - 24;
            final cellSize = available / game.cols;
            final boardWidth = cellSize * game.cols;
            final boardHeight = cellSize * game.rows;

            return Center(
              child: Container(
                width: boardWidth,
                height: boardHeight,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: GestureDetector(
                    onPanStart: (details) {
                      final pos = _cellFromOffset(details.localPosition, cellSize, game);
                      if (pos != null) game.startDrag(pos.$1, pos.$2);
                    },
                    onPanUpdate: (details) {
                      final pos = _cellFromOffset(details.localPosition, cellSize, game);
                      if (pos != null) game.updateDrag(pos.$1, pos.$2);
                    },
                    onPanEnd: (_) => game.endDrag(),
                    onTapUp: (details) {
                      final pos = _cellFromOffset(details.localPosition, cellSize, game);
                      if (pos != null) game.tapCell(pos.$1, pos.$2);
                    },
                    child: CustomPaint(
                      size: Size(boardWidth, boardHeight),
                      painter: _BoardPainter(
                        game: game,
                        cellSize: cellSize,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  (int, int)? _cellFromOffset(Offset offset, double cellSize, GameProvider game) {
    final c = (offset.dx / cellSize).floor();
    final r = (offset.dy / cellSize).floor();
    if (r < 0 || r >= game.rows || c < 0 || c >= game.cols) return null;
    return (r, c);
  }
}

class _BoardPainter extends CustomPainter {
  final GameProvider game;
  final double cellSize;

  _BoardPainter({required this.game, required this.cellSize});

  // Soft LinkedIn-style pastels
  static const List<Color> softColors = [
    Color(0xFFF8A5A5), // soft coral / pink-red
    Color(0xFFF7D794), // soft warm yellow
    Color(0xFF82E0AA), // soft mint
    Color(0xFF85C1E9), // soft sky blue
    Color(0xFFD2B4DE), // soft purple
  ];

  static const List<Color> strongColors = [
    Color(0xFFE74C3C),
    Color(0xFFF39C12),
    Color(0xFF27AE60),
    Color(0xFF2980B9),
    Color(0xFF8E44AD),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final grid = game.grid;
    final rows = game.rows;
    final cols = game.cols;

    // Clean white background
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);

    // Draw active (locked) patches
    for (final patch in game.activePatches.values) {
      final colorIndex = patch.colorId % softColors.length;
      final fillColor = softColors[colorIndex];
      final borderColor = strongColors[colorIndex].withOpacity(0.55);

      final rect = Rect.fromLTWH(
        patch.minCol * cellSize + 3,
        patch.minRow * cellSize + 3,
        (patch.maxCol - patch.minCol + 1) * cellSize - 6,
        (patch.maxRow - patch.minRow + 1) * cellSize - 6,
      );

      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(12));

      // Soft fill
      canvas.drawRRect(rrect, Paint()..color = fillColor);

      // Subtle border
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = borderColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }

    // Live selection preview while dragging
    if (game.isDragging &&
        game.selStartRow != null &&
        game.selEndRow != null) {
      final r0 = game.selStartRow!;
      final c0 = game.selStartCol!;
      final r1 = game.selEndRow!;
      final c1 = game.selEndCol!;

      final minR = r0 < r1 ? r0 : r1;
      final maxR = r0 > r1 ? r0 : r1;
      final minC = c0 < c1 ? c0 : c1;
      final maxC = c0 > c1 ? c0 : c1;

      // Try to detect if this selection would be valid (has exactly one clue)
      int clueCount = 0;
      int? colorId;
      for (int r = minR; r <= maxR; r++) {
        for (int c = minC; c <= maxC; c++) {
          if (grid[r][c].hasClue) {
            clueCount++;
            colorId = grid[r][c].colorId;
          }
        }
      }

      final area = (maxR - minR + 1) * (maxC - minC + 1);
      final isPotentialValid = clueCount == 1 &&
          colorId != null &&
          grid[minR][minC].clueNumber == null; // just visual

      Color previewColor;
      if (clueCount == 1 && colorId != null) {
        previewColor = softColors[colorId % softColors.length].withOpacity(0.55);
      } else {
        previewColor = Colors.blue.withOpacity(0.18);
      }

      final selRect = Rect.fromLTWH(
        minC * cellSize + 3,
        minR * cellSize + 3,
        (maxC - minC + 1) * cellSize - 6,
        (maxR - minR + 1) * cellSize - 6,
      );

      final selRRect = RRect.fromRectAndRadius(selRect, const Radius.circular(12));

      canvas.drawRRect(selRRect, Paint()..color = previewColor);

      canvas.drawRRect(
        selRRect,
        Paint()
          ..color = clueCount == 1 ? strongColors[(colorId ?? 0) % 5].withOpacity(0.7) : Colors.blueAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    // Very subtle grid lines (LinkedIn style – almost invisible)
    final linePaint = Paint()
      ..color = const Color(0xFFE8ECF0)
      ..strokeWidth = 1.0;

    for (int r = 0; r <= rows; r++) {
      final y = r * cellSize;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
    for (int c = 0; c <= cols; c++) {
      final x = c * cellSize;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }

    // Draw clue numbers
    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final cell = grid[r][c];
        if (!cell.hasClue) continue;

        final cx = c * cellSize + cellSize / 2;
        final cy = r * cellSize + cellSize / 2;

        final colorIndex = cell.colorId % strongColors.length;
        final numberColor = strongColors[colorIndex];

        // If this cell is already covered by a patch, make the number slightly bolder / darker
        final isCovered = cell.patchId != null;

        // Number
        textPainter.text = TextSpan(
          text: '${cell.clueNumber}',
          style: TextStyle(
            color: numberColor,
            fontWeight: FontWeight.w800,
            fontSize: cellSize * 0.38,
            height: 1.0,
          ),
        );
        textPainter.layout();
        textPainter.paint(
          canvas,
          Offset(cx - textPainter.width / 2, cy - textPainter.height / 2),
        );

        // Small shape indicator (tiny icon under the number if constrained)
        if (cell.shape != ShapeConstraint.none) {
          final iconPaint = Paint()
            ..color = numberColor.withOpacity(0.7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6;

          final iconSize = cellSize * 0.13;
          final iconY = cy + cellSize * 0.28;

          switch (cell.shape) {
            case ShapeConstraint.square:
              canvas.drawRect(
                Rect.fromCenter(center: Offset(cx, iconY), width: iconSize, height: iconSize),
                iconPaint,
              );
              break;
            case ShapeConstraint.wide:
              canvas.drawRect(
                Rect.fromCenter(
                  center: Offset(cx, iconY),
                  width: iconSize * 1.7,
                  height: iconSize * 0.65,
                ),
                iconPaint,
              );
              break;
            case ShapeConstraint.tall:
              canvas.drawRect(
                Rect.fromCenter(
                  center: Offset(cx, iconY),
                  width: iconSize * 0.65,
                  height: iconSize * 1.7,
                ),
                iconPaint,
              );
              break;
            default:
              break;
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BoardPainter oldDelegate) => true;
}
