import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static late SharedPreferences _p;

  static const keyUnlocked = 'unlocked_level';
  static const keyBestTimes = 'best_times';
  static const keyStars = 'level_stars';
  static const keySound = 'sound_enabled';
  static const keyMusic = 'music_enabled';
  static const keyVoice = 'voice_enabled';
  static const keyHaptics = 'haptics_enabled';
  static const keyOnboarding = 'onboarding_done';
  static const keySfxVol = 'sfx_vol';
  static const keyMusicVol = 'music_vol';
  static const keyVoiceVol = 'voice_vol';
  static const keyIntroVoice = 'intro_voice';
  static const keyReactVoice = 'react_voice';
  static const keyShowTimer = 'show_timer';
  static const keyShowSize = 'show_size';
  static const keyConfetti = 'confetti_on';
  static const keySkin = 'board_skin';
  static const keyDepth = 'board_depth';
  static const keyBgStyle = 'bg_style';
  static const keyStreak = 'daily_streak';
  static const keyDailyDone = 'daily_done_date';

  static Future<void> init() async {
    _p = await SharedPreferences.getInstance();
  }

  static int getInt(String k, int def) => _p.getInt(k) ?? def;
  static Future<void> setInt(String k, int v) => _p.setInt(k, v);
  static double getDouble(String k, double def) => _p.getDouble(k) ?? def;
  static Future<void> setDouble(String k, double v) => _p.setDouble(k, v);
  static String getStr(String k, String def) => _p.getString(k) ?? def;
  static Future<void> setStr(String k, String v) => _p.setString(k, v);
  static bool getBool(String k, bool def) => _p.getBool(k) ?? def;
  static Future<void> setBool(String k, bool v) => _p.setBool(k, v);

  /// Maps are stored as "level:value,level:value".
  static Map<int, int> readMap(String key) {
    final map = <int, int>{};
    final s = _p.getString(key);
    if (s == null || s.isEmpty) return map;
    for (final part in s.split(',')) {
      final kv = part.split(':');
      if (kv.length != 2) continue;
      final l = int.tryParse(kv[0]);
      final v = int.tryParse(kv[1]);
      if (l != null && v != null) map[l] = v;
    }
    return map;
  }

  static Future<void> writeMap(String key, Map<int, int> m) =>
      _p.setString(key, m.entries.map((e) => '${e.key}:${e.value}').join(','));

  static Future<void> clearProgress() async {
    await _p.remove(keyUnlocked);
    await _p.remove(keyBestTimes);
    await _p.remove(keyStars);
  }
}
