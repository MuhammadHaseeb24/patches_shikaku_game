# Patches / Shikaku Grid Puzzle

A complete, production-ready Flutter mobile game implementing the classic Shikaku (Patches) logic puzzle with **10,000+ procedurally generated levels**.

## Features

- **Deterministic procedural level generation** using seeded `Random(levelNumber)` – no need to ship thousands of level files.
- Grid sizes scale with difficulty:
  - Levels 1–100: 4×4 / 5×5 (Beginner)
  - Levels 101–1000: 6×6 (Medium)
  - Levels 1001–5000: 7×7 / 8×8 (Hard)
  - Levels 5001+: 9×9 / 10×10 (Expert)
- Optional shape constraints (square / wide / tall / freeform) that appear more frequently on easier levels.
- Smooth **drag-to-select** interaction via `GestureDetector` + `CustomPainter`.
- Pastel colored patches, rounded corners, haptic feedback.
- Undo / Reset, timer, level progress saved with `shared_preferences`.
- Clean architecture: models / services / providers / widgets / screens.

## How to Run

1. Make sure you have Flutter SDK installed (`flutter --version`).
2. Extract this project (or open the folder).
3. From the project root run:

```bash
flutter pub get
flutter run
```

## Project Structure

```
lib/
├── main.dart
├── models/
│   ├── cell.dart
│   ├── patch.dart
│   └── level.dart
├── services/
│   ├── level_generator.dart   # Deterministic seeded generator
│   └── storage_service.dart
├── providers/
│   └── game_provider.dart     # Game state, drag logic, win detection
├── widgets/
│   └── puzzle_board.dart      # CustomPainter + gesture handling
└── screens/
    ├── home_screen.dart
    ├── game_screen.dart
    └── level_complete_overlay.dart
```

## Gameplay Rules

1. Divide the entire grid into non-overlapping rectangles/squares.
2. Each rectangle must contain **exactly one** numbered clue.
3. The area of the rectangle must equal the clue number.
4. If a shape icon is present, the rectangle must match that constraint (square / wider / taller).
5. Drag from any cell to form a rectangle; release to lock it if valid. Tap a patch to remove it.

Enjoy the puzzle!
