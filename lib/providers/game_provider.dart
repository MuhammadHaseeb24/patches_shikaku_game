import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/cell.dart';
import '../models/level.dart';
import '../models/patch.dart';
import '../services/audio_service.dart';
import '../services/level_generator.dart';
import 'app_state.dart';

/// Result of evaluating a rectangular selection.
class SelectionEval {
  final int minR, maxR, minC, maxC;
  final int clueCount;
  final Cell? clue;
  final bool valid;

  const SelectionEval(this.minR, this.maxR, this.minC, this.maxC, this.clueCount, this.clue, this.valid);

  int get width => maxC - minC + 1;
  int get height => maxR - minR + 1;
  int get area => width * height;
}

class GameProvider extends ChangeNotifier {
  GameProvider(this.app);
  final AppState app;

  Level? _level;
  List<List<Cell>> _grid = [];
  final Map<int, Patch> _active = {};
  int _nextPatchId = 1000;

  // drag selection
  int? _sr, _sc, _er, _ec;
  bool _dragging = false;

  // rejected-selection flash (read by the painter)
  int rejectMs = 0;
  int rejectMinR = 0, rejectMaxR = 0, rejectMinC = 0, rejectMaxC = 0;

  final List<Map<int, Patch>> _history = [];

  // timer (separate notifier so the board is not rebuilt every second)
  Timer? _timer;
  final ValueNotifier<int> seconds = ValueNotifier<int>(0);

  bool _complete = false;
  bool _showOverlay = false;
  bool _paused = false;
  bool _disposed = false;
  int _token = 0;

  int hintsUsed = 0;
  int earnedStars = 0;
  bool newBest = false;
  int celebrateMs = 0;
  int bannerId = 0; // bumps every time a level intro banner should play
  int _errors = 0;
  bool _halfSaid = false;

  Level? get level => _level;
  List<List<Cell>> get grid => _grid;
  Map<int, Patch> get activePatches => _active;
  bool get isDragging => _dragging;
  bool get isComplete => _complete;
  bool get showCompleteOverlay => _showOverlay;
  bool get canUndo => _history.isNotEmpty && !_complete;
  int get rows => _level?.rows ?? 0;
  int get cols => _level?.cols ?? 0;
  bool get hasNext => (_level?.levelNumber ?? kMaxLevel) < kMaxLevel;

  int get coveredCells {
    int n = 0;
    for (final p in _active.values) {
      n += p.area;
    }
    return n;
  }

  double get progress => rows == 0 ? 0 : coveredCells / (rows * cols);

  static String fmt(int s) {
    final m = s ~/ 60;
    final r = s % 60;
    return '${m.toString().padLeft(2, '0')}:${r.toString().padLeft(2, '0')}';
  }

  // ───────────────────────── level lifecycle ─────────────────────────

  void loadLevel(int n, {bool announce = true}) {
    _timer?.cancel();
    _token++;
    _level = LevelGenerator.generate(n);
    _grid = _level!.grid.map((row) => row.map((c) => c.copyWith()).toList()).toList();
    _active.clear();
    _history.clear();
    _nextPatchId = 1000;
    seconds.value = 0;
    _complete = false;
    _showOverlay = false;
    _paused = false;
    hintsUsed = 0;
    earnedStars = 0;
    newBest = false;
    celebrateMs = 0;
    rejectMs = 0;
    _errors = 0;
    _halfSaid = false;
    _clearSel();
    _startTimer();
    if (announce) _announce(n);
    notifyListeners();
  }

  static const _intros = [
    "Level %n. Let's go!",
    'Level %n. You got this!',
    'Here comes level %n.',
    'Level %n. Show me your skills!',
    'Level %n. Think before you drag.',
    'Ready? Level %n.',
  ];

  /// Whoosh + spoken announcement at the start of every level.
  void _announce(int n) {
    bannerId++;
    AudioService.instance.sfx(Sfx.start);
    if (!app.introVoice) return;
    String line;
    if (n == 1) {
      line = 'Welcome to Patches! Drag across the board to build blocks.';
    } else if ((n - 1) % 100 == 0) {
      line = 'Welcome to world ${WorldTheme.worldNumber(n)}, ${WorldTheme.of(n).name}!';
    } else if (LevelGenerator.difficulty(n) != LevelGenerator.difficulty(n - 1)) {
      line = 'Level $n. Difficulty up: ${LevelGenerator.difficulty(n)}.';
    } else {
      line = _intros[n % _intros.length].replaceAll('%n', '$n');
    }
    Future.delayed(const Duration(milliseconds: 450), () {
      if (!_disposed) AudioService.instance.speak(line);
    });
  }

  void _react(String line) {
    if (app.reactVoice) AudioService.instance.speak(line);
  }

  void restart() {
    if (_level != null) loadLevel(_level!.levelNumber, announce: false);
  }

  bool nextLevel() {
    if (_level == null || !hasNext) return false;
    loadLevel(_level!.levelNumber + 1);
    return true;
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_complete && !_paused) seconds.value++;
    });
  }

  /// Stops the clock without notifying (safe to call from dispose()).
  void suspend() {
    _timer?.cancel();
    _timer = null;
  }

  void setPaused(bool v) => _paused = v;

  void dismissCompleteOverlay() {
    _showOverlay = false;
    notifyListeners();
  }

  // ───────────────────────── selection / drag ─────────────────────────

  void _clearSel() {
    _sr = _sc = _er = _ec = null;
    _dragging = false;
  }

  SelectionEval? currentSelection() {
    if (_sr == null || _sc == null || _er == null || _ec == null) return null;
    final r0 = _sr! < _er! ? _sr! : _er!;
    final r1 = _sr! > _er! ? _sr! : _er!;
    final c0 = _sc! < _ec! ? _sc! : _ec!;
    final c1 = _sc! > _ec! ? _sc! : _ec!;
    return _eval(r0, r1, c0, c1);
  }

  SelectionEval _eval(int r0, int r1, int c0, int c1) {
    int count = 0;
    Cell? clue;
    for (int r = r0; r <= r1; r++) {
      for (int c = c0; c <= c1; c++) {
        if (_grid[r][c].hasClue) {
          count++;
          clue = _grid[r][c];
        }
      }
    }
    final w = c1 - c0 + 1;
    final h = r1 - r0 + 1;
    final valid = count == 1 && clue != null && clue.clueNumber == w * h && _shapeOk(clue.shape, w, h);
    return SelectionEval(r0, r1, c0, c1, count, clue, valid);
  }

  bool _shapeOk(ShapeConstraint s, int w, int h) {
    switch (s) {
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

  void startDrag(int r, int c) {
    if (_complete || _level == null) return;
    _sr = _er = r;
    _sc = _ec = c;
    _dragging = true;
    app.haptic(HapticFeedback.lightImpact);
    AudioService.instance.sfx(Sfx.select, volume: 0.5);
    notifyListeners();
  }

  void updateDrag(int r, int c) {
    if (!_dragging || _complete) return;
    if (r != _er || c != _ec) {
      _er = r;
      _ec = c;
      app.haptic(HapticFeedback.selectionClick);
      AudioService.instance.sfx(Sfx.select, volume: 0.35);
      notifyListeners();
    }
  }

  void cancelDrag() {
    if (!_dragging) return;
    _clearSel();
    notifyListeners();
  }

  void endDrag() {
    if (!_dragging) return;
    final sel = currentSelection();
    _clearSel();
    if (sel == null || _complete) {
      notifyListeners();
      return;
    }

    // A single tap: remove the patch under the finger, or place a 1×1 patch.
    if (sel.area == 1) {
      final cell = _grid[sel.minR][sel.minC];
      if (cell.patchId != null) {
        _pushHistory();
        _removePatch(cell.patchId!);
        AudioService.instance.sfx(Sfx.remove);
        app.haptic(HapticFeedback.lightImpact);
      } else if (sel.valid) {
        _place(sel.minR, sel.maxR, sel.minC, sel.maxC, sel.clue!);
        return;
      }
      notifyListeners();
      return;
    }

    if (sel.valid) {
      _place(sel.minR, sel.maxR, sel.minC, sel.maxC, sel.clue!);
    } else {
      rejectMs = DateTime.now().millisecondsSinceEpoch;
      rejectMinR = sel.minR;
      rejectMaxR = sel.maxR;
      rejectMinC = sel.minC;
      rejectMaxC = sel.maxC;
      AudioService.instance.sfx(Sfx.error);
      app.haptic(HapticFeedback.heavyImpact);
      _errors++;
      if (_errors % 3 == 0) _react(_errors % 6 == 0 ? 'Check the number inside the block.' : 'Not quite. Try again!');
      notifyListeners();
    }
  }

  // ───────────────────────── patches ─────────────────────────

  void _place(int minR, int maxR, int minC, int maxC, Cell clue, {bool quiet = false}) {
    _pushHistory();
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

    final id = _nextPatchId++;
    _active[id] = Patch(
      id: id,
      minRow: minR,
      maxRow: maxR,
      minCol: minC,
      maxCol: maxC,
      clueNumber: clue.clueNumber!,
      shape: clue.shape,
      colorId: clue.colorId,
      clueRow: clue.row,
      clueCol: clue.col,
      createdMs: DateTime.now().millisecondsSinceEpoch,
    );
    for (int r = minR; r <= maxR; r++) {
      for (int c = minC; c <= maxC; c++) {
        _grid[r][c].patchId = id;
      }
    }

    if (!quiet) {
      AudioService.instance.sfx(Sfx.place);
      app.haptic(HapticFeedback.mediumImpact);
    }
    _checkWin();
    if (!_complete && !_halfSaid && progress >= 0.5) {
      _halfSaid = true;
      _react('Halfway there!');
    }
    notifyListeners();
  }

  void _removePatch(int id) {
    final p = _active.remove(id);
    if (p == null) return;
    for (int r = p.minRow; r <= p.maxRow; r++) {
      for (int c = p.minCol; c <= p.maxCol; c++) {
        if (_grid[r][c].patchId == id) _grid[r][c].patchId = null;
      }
    }
  }

  void _pushHistory() {
    _history.add(Map<int, Patch>.from(_active));
    if (_history.length > 40) _history.removeAt(0);
  }

  void undo() {
    if (_history.isEmpty || _complete) return;
    final prev = _history.removeLast();
    _active
      ..clear()
      ..addAll(prev);
    for (final row in _grid) {
      for (final cell in row) {
        cell.patchId = null;
      }
    }
    for (final p in _active.values) {
      for (int r = p.minRow; r <= p.maxRow; r++) {
        for (int c = p.minCol; c <= p.maxCol; c++) {
          _grid[r][c].patchId = p.id;
        }
      }
    }
    AudioService.instance.sfx(Sfx.remove, volume: 0.8);
    app.haptic(HapticFeedback.selectionClick);
    notifyListeners();
  }

  // ───────────────────────── hint ─────────────────────────

  bool _isPlaced(Patch sol) {
    for (final p in _active.values) {
      if (p.minRow == sol.minRow && p.maxRow == sol.maxRow && p.minCol == sol.minCol && p.maxCol == sol.maxCol) {
        return true;
      }
    }
    return false;
  }

  bool _areaFree(Patch sol) {
    for (int r = sol.minRow; r <= sol.maxRow; r++) {
      for (int c = sol.minCol; c <= sol.maxCol; c++) {
        if (_grid[r][c].patchId != null) return false;
      }
    }
    return true;
  }

  void useHint() {
    if (_level == null || _complete) return;
    Patch? pick;
    for (final sol in _level!.solutionPatches) {
      if (!_isPlaced(sol) && _areaFree(sol)) {
        pick = sol;
        break;
      }
    }
    if (pick == null) {
      for (final sol in _level!.solutionPatches) {
        if (!_isPlaced(sol)) {
          pick = sol;
          break;
        }
      }
    }
    if (pick == null) return;
    hintsUsed++;
    AudioService.instance.sfx(Sfx.hint);
    _react('Here is a hint.');
    app.haptic(HapticFeedback.mediumImpact);
    _place(pick.minRow, pick.maxRow, pick.minCol, pick.maxCol, _grid[pick.clueRow][pick.clueCol], quiet: true);
  }

  // ───────────────────────── win ─────────────────────────

  void _checkWin() {
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (_grid[r][c].patchId == null) return;
      }
    }
    // Every patch was validated on creation (one clue, right area, right
    // shape), so a fully covered board is a correct solution – whichever
    // way the player built it.
    _complete = true;
    _timer?.cancel();
    final secs = seconds.value;
    final par = _level!.parSeconds;
    int st = 1;
    if (hintsUsed == 0 && secs <= par) {
      st = 3;
    } else if (hintsUsed <= 1 && secs <= par * 2) {
      st = 2;
    }
    earnedStars = st;
    newBest = app.recordWin(_level!.levelNumber, secs, st);
    celebrateMs = DateTime.now().millisecondsSinceEpoch;

    AudioService.instance.sfx(Sfx.win);
    app.haptic(HapticFeedback.heavyImpact);
    Future.delayed(const Duration(milliseconds: 900), () {
      if (st == 3) {
        AudioService.instance.speak('Perfect! Three stars!');
      } else if (st == 2) {
        AudioService.instance.speak('Great job! Level complete.');
      } else {
        AudioService.instance.speak('Level complete. Well done!');
      }
    });

    final token = _token;
    Future.delayed(const Duration(milliseconds: 1700), () {
      if (_disposed || token != _token || !_complete) return;
      _showOverlay = true;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    seconds.dispose();
    super.dispose();
  }
}
