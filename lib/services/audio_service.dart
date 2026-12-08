import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

enum Sfx { click, select, place, remove, error, hint, win, star, start, swipe }

/// Sound effects (generated .wav files), background music and a spoken
/// announcer (text-to-speech). Every call is fail-safe: if audio is
/// unavailable the game simply continues silently.
class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  final Map<Sfx, List<AudioPlayer>> _players = {};
  final Map<Sfx, int> _rr = {};
  AudioPlayer? _music;
  FlutterTts? _tts;
  bool _ready = false;

  bool sfxOn = true;
  bool musicOn = true;
  bool voiceOn = true;
  double sfxVol = 1.0;
  double musicVol = 0.6;
  double voiceVol = 1.0;

  Future<void> init() async {
    if (_ready) return;
    _ready = true;
    try {
      for (final s in Sfx.values) {
        final list = <AudioPlayer>[];
        for (int i = 0; i < 2; i++) {
          final p = AudioPlayer();
          await p.setPlayerMode(PlayerMode.lowLatency);
          await p.setReleaseMode(ReleaseMode.stop);
          await p.setSource(AssetSource('sfx/${s.name}.wav'));
          list.add(p);
        }
        _players[s] = list;
      }
    } catch (e) {
      debugPrint('SFX init failed: $e');
    }
    try {
      _music = AudioPlayer();
      await _music!.setReleaseMode(ReleaseMode.loop);
    } catch (e) {
      debugPrint('Music init failed: $e');
    }
    try {
      _tts = FlutterTts();
      await _tts!.setLanguage('en-US');
      await _tts!.setSpeechRate(0.47);
      await _tts!.setPitch(1.12);
      await _tts!.setVolume(voiceVol);
    } catch (e) {
      debugPrint('TTS init failed: $e');
    }
    if (musicOn) startMusic();
  }

  void configure({
    required bool sound,
    required bool music,
    required bool voice,
    required double sfxVolume,
    required double musicVolume,
    required double voiceVolume,
  }) {
    sfxOn = sound;
    voiceOn = voice;
    musicOn = music;
    sfxVol = sfxVolume;
    musicVol = musicVolume;
    voiceVol = voiceVolume;
    if (!_ready) return;
    try {
      _music?.setVolume(musicVol * 0.5);
      _tts?.setVolume(voiceVol);
    } catch (_) {}
    if (music) {
      startMusic();
    } else {
      _music?.pause();
    }
    if (!voice) _tts?.stop();
  }

  void sfx(Sfx s, {double volume = 1.0}) {
    if (!sfxOn) return;
    final list = _players[s];
    if (list == null || list.isEmpty) return;
    final i = (_rr[s] ?? 0) % list.length;
    _rr[s] = i + 1;
    try {
      list[i].play(AssetSource('sfx/${s.name}.wav'), volume: (volume * sfxVol).clamp(0.0, 1.0).toDouble()).catchError((Object e) {});
    } catch (_) {}
  }

  Future<void> startMusic() async {
    final m = _music;
    if (!musicOn || m == null) return;
    try {
      final st = m.state;
      if (st == PlayerState.playing) return;
      if (st == PlayerState.paused) {
        await m.resume();
        return;
      }
      await m.play(AssetSource('music/bgm.wav'), volume: musicVol * 0.5);
    } catch (e) {
      debugPrint('Music failed: $e');
    }
  }

  void onPause() {
    try {
      _music?.pause();
      _tts?.stop();
    } catch (_) {}
  }

  void onResume() {
    if (musicOn) startMusic();
  }

  Future<void> speak(String text) async {
    if (!voiceOn || _tts == null) return;
    try {
      await _tts!.stop();
      await _tts!.speak(text);
    } catch (_) {}
  }
}
