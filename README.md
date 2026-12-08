# PATCHES – 3D Block Puzzle (Shikaku)

Professional Flutter puzzle game with a 3D tilted board, 10,000 levels, roadmap level map,
sound effects, music, voice announcer, animated splash and onboarding. Fully offline.

## Setup (one time)

```bash
# 1) Unzip, open a terminal inside the patches_game folder
flutter create --org com.haseeb --project-name patches_game .   # creates android/ ios/ folders (lib/ is kept)
flutter pub get
dart run flutter_launcher_icons                                  # app icon
flutter run
```

**Android 11+ (voice / TTS):** add this inside `<manifest>` of `android/app/src/main/AndroidManifest.xml`
(next to `<application>`), otherwise the spoken voice may stay silent:

```xml
<queries>
  <intent><action android:name="android.intent.action.TTS_SERVICE"/></intent>
</queries>
```

## How it plays
- Press on a cell and drag to **any side/corner** (up, down, left, right, diagonal) – start and end can be in any order.
- Release: if the block has **exactly one number**, its **area equals the number** and it matches the
  square / wide / tall icon, it locks in with a drop animation. Otherwise it is rejected (red shake + error sound).
- Tap a block to remove it. Tapping a "1" places a 1×1 block.
- Fill the whole board – **any valid arrangement wins** (you don't need to match one fixed solution).
- 3 stars: no hints and under par time (cells × 3 s).

## What's new in v2.1
- **Bottom navigation bar** (Play · Levels · Style · Settings) with glowing animated tabs
- **Futuristic neon UI**: space-grid / aurora backgrounds, glass cards, glowing text and buttons
- **Announcer voice + whoosh on every level** ("Level 12. You got this!", world welcomes, difficulty-up calls,
  halfway / mistake / hint reactions) + animated "LEVEL N" banner
- **Daily Challenge** with a fire streak
- **Style tab**: 4 board skins (Neon, Candy, Frost, Sunset), 3D depth (Soft/Normal/Deep), 3 backgrounds
- **Settings tab**: separate sliders for effects / music / voice volume, level-intro voice, reactions,
  vibration, timer, size label, confetti, replay tutorial, reset
- **Cleaner onboarding**: 3 short animated pages

## Features
- Perspective 3D board (custom projection, extruded blocks, drop/bounce, win wave, confetti)
- 10,000 deterministic, always-solvable levels (`kMaxLevel` in `lib/core/constants.dart`), 4×4 up to 11×9 boards
- Roadmap with 6 themed worlds (Meadow, Candy, Ocean, Desert, Forest, Galaxy), stars, locks, go-to-level
- Generated SFX + music in `assets/` (replace the .wav files with your own if you like)
- Voice announcer (TTS), vibration, settings, pause menu, progress saving
- Responsive: phones, tablets, portrait and landscape

## Tips
- Set `kUnlockAll = true` in `lib/core/constants.dart` to test any level.
- Run `flutter test` – it verifies all 10,000 levels are fully tiled and solvable.
