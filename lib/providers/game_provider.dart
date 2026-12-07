import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/cell.dart';
import '../models/level.dart';
import '../models/patch.dart';
import '../services/level_generator.dart';
import '../services/storage_service.dart';

class GameProvider extends ChangeNotifier {
  Level? _level;
  List<List<Cell>> _grid = [];
  final Map<int, Patch> _activePatches = {};
  int _nextPatchId = 1000; // start high so it doesn't clash with solution ids

  // Selection while dragging
  int? _selStartRow, _selStartCol;
  int? _selEndRow, _selEndCol;
  bool _isDragging = false;

  // History for Undo
  final List<Map<int, Patch>> _history = [];
  final List<List<List<int?>>> _patchIdHistory = [];

  // Timer
  Timer? _timer;
  int _elapsedSeconds = 0;
  bool _isComplete = false;
  bool _showCompleteOverlay = false;

  // Settings
  bool hapticsEnabled = true;
  int unlockedLevel = 1;

  // Pastel colors
  static const List<int> pastelColors = [
    0xFFFF6B6B, // coral red
    0xFFFFD93D, // warm yellow
    0xFF6BCB77, // mint green
    0xFF4D96FF, // sky blue
    0xFF9B59B6, // soft purple
  ];

  Level? get level => _level;
  List<List<Cell>> get grid => _grid;
  Map<int, Patch> get activePatches => _activePatches;
  bool get isDragging => _isDragging;
  int? get selStartRow => _selStartRow;
  int? get selStartCol => _selStartCol;
  int? get selEndRow => _selEndRow;
  int? get selEndCol => _selEndCol;
  int get elapsedSeconds => _elapsedSeconds;
  bool get isComplete => _isComplete;
  bool get showCompleteOverlay => _showCompleteOverlay;
  bool get canUndo => _history.isNotEmpty;

  int get rows => _level?.rows ?? 0;
  int get cols => _level?.cols ?? 0;

  Future<void> init() async {
    unlockedLevel = await StorageService.getUnlockedLevel();
    hapticsEnabled = await StorageService.isHapticsEnabled();
    notifyListeners();
  }

  void loadLevel(int levelNumber) {
    _timer?.cancel();
    _level = LevelGenerator.generate(levelNumber);
    _grid = _level!.grid.map((row) => row.map((c) => c.copyWith()).toList()).toList();
    _activePatches.clear();
    _nextPatchId = 1000;
    _history.clear();
    _patchIdHistory.clear();
    _elapsedSeconds = 0;
    _isComplete = false;
    _showCompleteOverlay = false;
    _clearSelection();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_isComplete) {
        _elapsedSeconds++;
        notifyListeners();
      }
    });

    notifyListeners();
  }

  void _clearSelection() {
    _selStartRow = _selStartCol = _selEndRow = _selEndCol = null;
    _isDragging = false;
  }

  void startDrag(int row, int col) {
    if (_isComplete) return;
    _selStartRow = row;
    _selStartCol = col;
    _selEndRow = row;
    _selEndCol = col;
    _isDragging = true;
    if (hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    notifyListeners();
  }

  void updateDrag(int row, int col) {
    if (!_isDragging || _isComplete) return;
    if (row != _selEndRow || col != _selEndCol) {
      _selEndRow = row;
      _selEndCol = col;
      if (hapticsEnabled) {
        HapticFeedback.selectionClick();
      }
      notifyListeners();
    }
  }

  void endDrag() {
    if (!_isDragging || _isComplete) return;
    _isDragging = false;

    final r0 = _selStartRow!;
    final c0 = _selStartCol!;
    final r1 = _selEndRow!;
    final c1 = _selEndCol!;

    final minR = r0 < r1 ? r0 : r1;
    final maxR = r0 > r1 ? r0 : r1;
    final minC = c0 < c1 ? c0 : c1;
    final maxC = c0 > c1 ? c0 : c1;

    final width = maxC - minC + 1;
    final height = maxR - minR + 1;
    final area = width * height;

    // Find if there is exactly one clue inside the selection
    int? clueNum;
    ShapeConstraint? clueShape;
    int? clueColor;
    int clueCount = 0;
    int? clueR, clueC;

    for (int r = minR; r <= maxR; r++) {
      for (int c = minC; c <= maxC; c++) {
        final cell = _grid[r][c];
        if (cell.hasClue) {
          clueCount++;
          clueNum = cell.clueNumber;
          clueShape = cell.shape;
          clueColor = cell.colorId;
          clueR = r;
          clueC = c;
        }
      }
    }

    bool valid = clueCount == 1 &&
        clueNum == area &&
        _shapeMatches(clueShape!, width, height);

    if (valid) {
      // Save history for undo
      _pushHistory();

      // Remove any overlapping existing patches
      final toRemove = <int>{};
      for (int r = minR; r <= maxR; r++) {
        for (int c = minC; c <= maxC; c++) {
          final pid = _grid[r][c].patchId;
          if (pid != null) toRemove.add(pid);
        }
      }
      for (final pid in toRemove) {
        _removePatch(pid);
      }

      // Create new patch
      final newId = _nextPatchId++;
      final patch = Patch(
        id: newId,
        minRow: minR,
        maxRow: maxR,
        minCol: minC,
        maxCol: maxC,
        clueNumber: clueNum!,
        shape: clueShape!,
        colorId: clueColor!,
        clueRow: clueR!,
        clueCol: clueC!,
      );
      _activePatches[newId] = patch;

      for (int r = minR; r <= maxR; r++) {
        for (int c = minC; c <= maxC; c++) {
          _grid[r][c] = _grid[r][c].copyWith(patchId: newId);
        }
      }

      if (hapticsEnabled) {
        HapticFeedback.mediumImpact();
      }

      _checkWin();
    }

    _clearSelection();
    notifyListeners();
  }

  bool _shapeMatches(ShapeConstraint shape, int w, int h) {
    switch (shape) {
      case ShapeConstraint.square:
        return w == h;
      case ShapeConstraint.wide:
        return w > h;
      case ShapeConstraint.tall:
        return h > w;
      case ShapeConstraint.none:
        return true;
    }
  }

  void tapCell(int row, int col) {
    if (_isComplete) return;
    final pid = _grid[row][col].patchId;
    if (pid != null) {
      _pushHistory();
      _removePatch(pid);
      notifyListeners();
    }
  }

  void _removePatch(int id) {
    final patch = _activePatches.remove(id);
    if (patch == null) return;
    for (int r = patch.minRow; r <= patch.maxRow; r++) {
      for (int c = patch.minCol; c <= patch.maxCol; c++) {
        if (_grid[r][c].patchId == id) {
          _grid[r][c] = _grid[r][c].copyWith(clearPatch: true);
        }
      }
    }
  }

  void _pushHistory() {
    // Deep-ish copy of current patches and patchIds
    final patchCopy = Map<int, Patch>.from(_activePatches);
    _history.add(patchCopy);

    final idGrid = List.generate(rows, (r) {
      return List.generate(cols, (c) => _grid[r][c].patchId);
    });
    _patchIdHistory.add(idGrid);

    // Limit history size
    if (_history.length > 30) {
      _history.removeAt(0);
      _patchIdHistory.removeAt(0);
    }
  }

  void undo() {
    if (_history.isEmpty || _isComplete) return;
    final prevPatches = _history.removeLast();
    final prevIds = _patchIdHistory.removeLast();

    _activePatches
      ..clear()
      ..addAll(prevPatches);

    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        _grid[r][c] = _grid[r][c].copyWith(
          patchId: prevIds[r][c],
          clearPatch: prevIds[r][c] == null,
        );
      }
    }
    notifyListeners();
  }

  void reset() {
    if (_level == null) return;
    _pushHistory(); // so user can undo a reset if wanted? optional
    _activePatches.clear();
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        _grid[r][c] = _grid[r][c].copyWith(clearPatch: true);
      }
    }
    _isComplete = false;
    _showCompleteOverlay = false;
    notifyListeners();
  }

  void _checkWin() {
    // All cells covered?
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (_grid[r][c].patchId == null) return;
      }
    }

    // Every patch valid (already enforced on creation) and exactly one clue each (also enforced)
    // Extra safety: count clues per patch
    final clueCountPerPatch = <int, int>{};
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final cell = _grid[r][c];
        if (cell.hasClue && cell.patchId != null) {
          clueCountPerPatch[cell.patchId!] = (clueCountPerPatch[cell.patchId!] ?? 0) + 1;
        }
      }
    }
    for (final entry in clueCountPerPatch.entries) {
      if (entry.value != 1) return;
    }

    // Win!
    _isComplete = true;
    _timer?.cancel();
    _showCompleteOverlay = true;

    // Persist progress
    final next = (_level!.levelNumber) + 1;
    StorageService.setUnlockedLevel(next);
    StorageService.setBestTime(_level!.levelNumber, _elapsedSeconds);
    unlockedLevel = next > unlockedLevel ? next : unlockedLevel;

    notifyListeners();
  }

  void dismissCompleteOverlay() {
    _showCompleteOverlay = false;
    notifyListeners();
  }

  void nextLevel() {
    if (_level == null) return;
    loadLevel(_level!.levelNumber + 1);
  }

  /// Simple hint: place one correct patch from the solution that is not yet placed.
  void useHint() {
    if (_level == null || _isComplete) return;

    // Find a solution patch that is not fully covered yet
    for (final sol in _level!.solutionPatches) {
      bool alreadyPlaced = false;

      // Check if this exact region is already covered by a player patch
      for (final playerPatch in _activePatches.values) {
        if (playerPatch.minRow == sol.minRow &&
            playerPatch.maxRow == sol.maxRow &&
            playerPatch.minCol == sol.minCol &&
            playerPatch.maxCol == sol.maxCol) {
          alreadyPlaced = true;
          break;
        }
      }

      if (!alreadyPlaced) {
        _pushHistory();

        // Remove any overlapping player patches first
        final toRemove = <int>{};
        for (int r = sol.minRow; r <= sol.maxRow; r++) {
          for (int c = sol.minCol; c <= sol.maxCol; c++) {
            final pid = _grid[r][c].patchId;
            if (pid != null) toRemove.add(pid);
          }
        }
        for (final pid in toRemove) {
          _removePatch(pid);
        }

        // Place the correct patch
        final newId = _nextPatchId++;
        final patch = Patch(
          id: newId,
          minRow: sol.minRow,
          maxRow: sol.maxRow,
          minCol: sol.minCol,
          maxCol: sol.maxCol,
          clueNumber: sol.clueNumber,
          shape: sol.shape,
          colorId: sol.colorId,
          clueRow: sol.clueRow,
          clueCol: sol.clueCol,
        );
        _activePatches[newId] = patch;

        for (int r = sol.minRow; r <= sol.maxRow; r++) {
          for (int c = sol.minCol; c <= sol.maxCol; c++) {
            _grid[r][c] = _grid[r][c].copyWith(patchId: newId);
          }
        }

        if (hapticsEnabled) {
          HapticFeedback.mediumImpact();
        }

        _checkWin();
        notifyListeners();
        return;
      }
    }
  }

  String get formattedTime {
    final m = _elapsedSeconds ~/ 60;
    final s = _elapsedSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

