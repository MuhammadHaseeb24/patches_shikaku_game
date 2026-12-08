import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../core/constants.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';

/// Progress + settings that live for the whole app session.
class AppState extends ChangeNotifier {
  int unlockedLevel = 1;
  Map<int, int> stars = {};
  Map<int, int> bestTimes = {};

  bool soundOn = true;
  bool musicOn = true;
  bool voiceOn = true;
  bool hapticsOn = true;
  bool onboardingDone = false;

  void load() {
    unlockedLevel = StorageService.getInt(StorageService.keyUnlocked, 1);
    stars = StorageService.readMap(StorageService.keyStars);
    bestTimes = StorageService.readMap(StorageService.keyBestTimes);
    soundOn = StorageService.getBool(StorageService.keySound, true);
    musicOn = StorageService.getBool(StorageService.keyMusic, true);
    voiceOn = StorageService.getBool(StorageService.keyVoice, true);
    hapticsOn = StorageService.getBool(StorageService.keyHaptics, true);
    onboardingDone = StorageService.getBool(StorageService.keyOnboarding, false);
    _applyAudio();
  }

  int get totalStars => stars.values.fold(0, (a, b) => a + b);
  int get completedCount => stars.length;
  bool isUnlocked(int level) => kUnlockAll || level <= unlockedLevel;

  void _applyAudio() => AudioService.instance.configure(sound: soundOn, music: musicOn, voice: voiceOn);

  void tick() {
    AudioService.instance.sfx(Sfx.click);
    if (hapticsOn) HapticFeedback.selectionClick();
  }

  void haptic(void Function() fn) {
    if (hapticsOn) fn();
  }

  void setSound(bool v) {
    soundOn = v;
    StorageService.setBool(StorageService.keySound, v);
    _applyAudio();
    notifyListeners();
  }

  void setMusic(bool v) {
    musicOn = v;
    StorageService.setBool(StorageService.keyMusic, v);
    _applyAudio();
    notifyListeners();
  }

  void setVoice(bool v) {
    voiceOn = v;
    StorageService.setBool(StorageService.keyVoice, v);
    _applyAudio();
    notifyListeners();
  }

  void setHaptics(bool v) {
    hapticsOn = v;
    StorageService.setBool(StorageService.keyHaptics, v);
    notifyListeners();
  }

  void finishOnboarding() {
    onboardingDone = true;
    StorageService.setBool(StorageService.keyOnboarding, true);
    notifyListeners();
  }

  /// Returns true when [seconds] is a new best time for the level.
  bool recordWin(int level, int seconds, int starCount) {
    bool newBest = false;
    final prev = bestTimes[level];
    if (prev == null || seconds < prev) {
      bestTimes[level] = seconds;
      newBest = true;
      StorageService.writeMap(StorageService.keyBestTimes, bestTimes);
    }
    if (starCount > (stars[level] ?? 0)) {
      stars[level] = starCount;
      StorageService.writeMap(StorageService.keyStars, stars);
    }
    final next = level + 1 > kMaxLevel ? kMaxLevel : level + 1;
    if (next > unlockedLevel) {
      unlockedLevel = next;
      StorageService.setInt(StorageService.keyUnlocked, next);
    }
    notifyListeners();
    return newBest;
  }

  Future<void> resetProgress() async {
    await StorageService.clearProgress();
    unlockedLevel = 1;
    stars = {};
    bestTimes = {};
    notifyListeners();
  }
}
