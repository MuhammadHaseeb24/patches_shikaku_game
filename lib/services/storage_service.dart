import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const _keyUnlocked = 'unlocked_level';
  static const _keyBestTimes = 'best_times';
  static const _keySound = 'sound_enabled';
  static const _keyHaptics = 'haptics_enabled';

  static Future<int> getUnlockedLevel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyUnlocked) ?? 1;
  }

  static Future<void> setUnlockedLevel(int level) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(_keyUnlocked) ?? 1;
    if (level > current) {
      await prefs.setInt(_keyUnlocked, level);
    }
  }

  static Future<int?> getBestTime(int level) async {
    final prefs = await SharedPreferences.getInstance();
    final map = prefs.getString(_keyBestTimes);
    if (map == null) return null;
    // Simple encoding: "level:time,level:time,..."
    final parts = map.split(',');
    for (final p in parts) {
      final kv = p.split(':');
      if (kv.length == 2 && int.tryParse(kv[0]) == level) {
        return int.tryParse(kv[1]);
      }
    }
    return null;
  }

  static Future<void> setBestTime(int level, int seconds) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_keyBestTimes) ?? '';
    final map = <int, int>{};
    if (existing.isNotEmpty) {
      for (final p in existing.split(',')) {
        final kv = p.split(':');
        if (kv.length == 2) {
          final l = int.tryParse(kv[0]);
          final t = int.tryParse(kv[1]);
          if (l != null && t != null) map[l] = t;
        }
      }
    }
    final prev = map[level];
    if (prev == null || seconds < prev) {
      map[level] = seconds;
      final encoded = map.entries.map((e) => '${e.key}:${e.value}').join(',');
      await prefs.setString(_keyBestTimes, encoded);
    }
  }

  static Future<bool> isSoundEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keySound) ?? true;
  }

  static Future<void> setSoundEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keySound, value);
  }

  static Future<bool> isHapticsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyHaptics) ?? true;
  }

  static Future<void> setHapticsEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyHaptics, value);
  }
}
