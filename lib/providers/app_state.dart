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

  // audio
  bool soundOn = true;
  bool musicOn = true;
  bool voiceOn = true;
  double sfxVol = 1.0;
  double musicVol = 0.6;
  double voiceVol = 1.0;
  bool introVoice = true; // announcer speaks at the start of every level
  bool reactVoice = true; // announcer reacts to mistakes / hints / progress

  // gameplay + look
  bool hapticsOn = true;
  bool showTimer = true;
  bool showSize = true;
  bool confettiOn = true;
  int skin = 0;
  int depth = 1; // 0 low, 1 normal, 2 high 3D tilt
  int bgStyle = 0; // 0 space grid, 1 aurora, 2 clean

  bool onboardingDone = false;
  int streak = 0;

  static const List<double> tilts = [0.3, 0.52, 0.72];

  void load() {
    unlockedLevel = StorageService.getInt(StorageService.keyUnlocked, 1);
    stars = StorageService.readMap(StorageService.keyStars);
    bestTimes = StorageService.readMap(StorageService.keyBestTimes);
    soundOn = StorageService.getBool(StorageService.keySound, true);
    musicOn = StorageService.getBool(StorageService.keyMusic, true);
    voiceOn = StorageService.getBool(StorageService.keyVoice, true);
    sfxVol = StorageService.getDouble(StorageService.keySfxVol, 1.0);
    musicVol = StorageService.getDouble(StorageService.keyMusicVol, 0.6);
    voiceVol = StorageService.getDouble(StorageService.keyVoiceVol, 1.0);
    introVoice = StorageService.getBool(StorageService.keyIntroVoice, true);
    reactVoice = StorageService.getBool(StorageService.keyReactVoice, true);
    hapticsOn = StorageService.getBool(StorageService.keyHaptics, true);
    showTimer = StorageService.getBool(StorageService.keyShowTimer, true);
    showSize = StorageService.getBool(StorageService.keyShowSize, true);
    confettiOn = StorageService.getBool(StorageService.keyConfetti, true);
    skin = StorageService.getInt(StorageService.keySkin, 0);
    depth = StorageService.getInt(StorageService.keyDepth, 1);
    bgStyle = StorageService.getInt(StorageService.keyBgStyle, 0);
    onboardingDone = StorageService.getBool(StorageService.keyOnboarding, false);
    streak = StorageService.getInt(StorageService.keyStreak, 0);
    _applyAudio();
  }

  int get totalStars => stars.values.fold(0, (a, b) => a + b);
  int get completedCount => stars.length;
  bool isUnlocked(int level) => kUnlockAll || level <= unlockedLevel;
  double get tilt => tilts[depth < 0 ? 0 : (depth > 2 ? 2 : depth)];

  // ───────────── daily challenge ─────────────

  static String _key(DateTime d) => '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';
  String get todayKey => _key(DateTime.now());

  /// A different level every day (same for everyone on the same date).
  int get dailyLevel {
    final d = DateTime.now();
    final seed = d.year * 400 + d.month * 31 + d.day;
    return 150 + (seed * 7919) % 3850;
  }

  bool get dailyDone => StorageService.getStr(StorageService.keyDailyDone, '') == todayKey;

  /// Streak shown on screen (0 if a day was missed).
  int get activeStreak {
    final last = StorageService.getStr(StorageService.keyDailyDone, '');
    if (last.isEmpty) return 0;
    final yesterday = _key(DateTime.now().subtract(const Duration(days: 1)));
    return (last == todayKey || last == yesterday) ? streak : 0;
  }

  void _completeDaily() {
    final last = StorageService.getStr(StorageService.keyDailyDone, '');
    final yesterday = _key(DateTime.now().subtract(const Duration(days: 1)));
    streak = (last == yesterday) ? streak + 1 : 1;
    StorageService.setInt(StorageService.keyStreak, streak);
    StorageService.setStr(StorageService.keyDailyDone, todayKey);
  }

  // ───────────── audio / feedback ─────────────

  void _applyAudio() => AudioService.instance.configure(
        sound: soundOn,
        music: musicOn,
        voice: voiceOn,
        sfxVolume: sfxVol,
        musicVolume: musicVol,
        voiceVolume: voiceVol,
      );

  void tick() {
    AudioService.instance.sfx(Sfx.click);
    if (hapticsOn) HapticFeedback.selectionClick();
  }

  void haptic(void Function() fn) {
    if (hapticsOn) fn();
  }

  void _save(void Function() change, {String? boolKey, bool? boolVal, bool audio = false}) {
    change();
    if (boolKey != null && boolVal != null) StorageService.setBool(boolKey, boolVal);
    if (audio) _applyAudio();
    notifyListeners();
  }

  void setSound(bool v) => _save(() => soundOn = v, boolKey: StorageService.keySound, boolVal: v, audio: true);
  void setMusic(bool v) => _save(() => musicOn = v, boolKey: StorageService.keyMusic, boolVal: v, audio: true);
  void setVoice(bool v) => _save(() => voiceOn = v, boolKey: StorageService.keyVoice, boolVal: v, audio: true);
  void setHaptics(bool v) => _save(() => hapticsOn = v, boolKey: StorageService.keyHaptics, boolVal: v);
  void setIntroVoice(bool v) => _save(() => introVoice = v, boolKey: StorageService.keyIntroVoice, boolVal: v);
  void setReactVoice(bool v) => _save(() => reactVoice = v, boolKey: StorageService.keyReactVoice, boolVal: v);
  void setShowTimer(bool v) => _save(() => showTimer = v, boolKey: StorageService.keyShowTimer, boolVal: v);
  void setShowSize(bool v) => _save(() => showSize = v, boolKey: StorageService.keyShowSize, boolVal: v);
  void setConfetti(bool v) => _save(() => confettiOn = v, boolKey: StorageService.keyConfetti, boolVal: v);

  void setSfxVol(double v, {bool save = false}) {
    sfxVol = v;
    _applyAudio();
    if (save) StorageService.setDouble(StorageService.keySfxVol, v);
    notifyListeners();
  }

  void setMusicVol(double v, {bool save = false}) {
    musicVol = v;
    _applyAudio();
    if (save) StorageService.setDouble(StorageService.keyMusicVol, v);
    notifyListeners();
  }

  void setVoiceVol(double v, {bool save = false}) {
    voiceVol = v;
    _applyAudio();
    if (save) StorageService.setDouble(StorageService.keyVoiceVol, v);
    notifyListeners();
  }

  void setSkin(int v) {
    skin = v;
    StorageService.setInt(StorageService.keySkin, v);
    notifyListeners();
  }

  void setDepth(int v) {
    depth = v;
    StorageService.setInt(StorageService.keyDepth, v);
    notifyListeners();
  }

  void setBgStyle(int v) {
    bgStyle = v;
    StorageService.setInt(StorageService.keyBgStyle, v);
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
    // only the level you were actually on moves the road forward
    final next = level + 1 > kMaxLevel ? kMaxLevel : level + 1;
    if (level <= unlockedLevel && next > unlockedLevel) {
      unlockedLevel = next;
      StorageService.setInt(StorageService.keyUnlocked, next);
    }
    if (level == dailyLevel && !dailyDone) _completeDaily();
    notifyListeners();
    return newBest;
  }

  Future<void> resetProgress() async {
    await StorageService.clearProgress();
    unlockedLevel = 1;
    stars = {};
    bestTimes = {};
    streak = 0;
    await StorageService.setStr(StorageService.keyDailyDone, '');
    await StorageService.setInt(StorageService.keyStreak, 0);
    notifyListeners();
  }
}
