import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../state/game_progress.dart';

/// Short one-shot sound effects.
enum Sfx { click, place, success, cashout, coin, fail, levelUp, win, drop }

/// Looping background music beds.
enum Bgm { menu, game }

/// Global audio system: one looping player for music plus throwaway players
/// for overlapping SFX. Honours the player's sound/music/volume preferences
/// (read live from [GameProgress]) and pauses music while backgrounded.
class AudioService with WidgetsBindingObserver {
  AudioService._(this._progress);

  static AudioService? _instance;
  static AudioService get instance {
    final i = _instance;
    if (i == null) throw StateError('AudioService.init() not called');
    return i;
  }

  /// Null-safe helpers — no-op until [init] has run (or if audio failed to
  /// initialise). The gameplay engine uses these so it never hard-crashes on a
  /// missing audio backend (and so it stays testable without the plugin).
  static void sfx(Sfx s) => _instance?.playSfx(s);
  static void music(Bgm b) => _instance?.playBgm(b);
  static void haptic({bool heavy = false}) => _instance?.vibrate(heavy: heavy);

  // audioplayers' AssetSource resolves paths under the bundle's `assets/` dir.
  static const _bgmMenu = 'sfx/music.mp3';
  static const _bgmGame = 'sfx/music.mp3';

  final GameProgress _progress;
  final AudioPlayer _bgm = AudioPlayer(playerId: 'ts_bgm');
  Bgm? _current;
  bool _foreground = true;

  static Future<void> init(GameProgress progress) async {
    if (_instance != null) return;
    final svc = AudioService._(progress);
    _instance = svc;

    final ctx = AudioContext(
      android: const AudioContextAndroid(
        isSpeakerphoneOn: false,
        stayAwake: false,
        contentType: AndroidContentType.music,
        usageType: AndroidUsageType.media,
        audioFocus: AndroidAudioFocus.none,
      ),
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.playback,
        options: const {AVAudioSessionOptions.mixWithOthers},
      ),
    );
    try {
      await AudioPlayer.global.setAudioContext(ctx);
      await svc._bgm.setAudioContext(ctx);
    } catch (e) {
      debugPrint('AudioService: context setup failed: $e');
    }
    await svc._bgm.setReleaseMode(ReleaseMode.loop);
    await svc._bgm.setVolume(progress.musicVol);
    progress.addListener(svc._onProgressChanged);
    WidgetsBinding.instance.addObserver(svc);
  }

  void _onProgressChanged() {
    if (_progress.music && _foreground) {
      _bgm.setVolume(_progress.musicVol);
      if (_current != null && _bgm.state != PlayerState.playing) {
        _bgm.resume();
      }
    } else {
      _bgm.pause();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final fg = state == AppLifecycleState.resumed;
    if (fg == _foreground) return;
    _foreground = fg;
    if (!fg) {
      _bgm.pause();
    } else if (_progress.music && _current != null) {
      _bgm.resume();
    }
  }

  String _bgmPath(Bgm b) => b == Bgm.menu ? _bgmMenu : _bgmGame;

  String _sfxPath(Sfx s) {
    switch (s) {
      case Sfx.click:
        return 'sfx/button_click.wav';
      case Sfx.place:
        return 'sfx/block_place.wav';
      case Sfx.success:
        return 'sfx/success.wav';
      case Sfx.cashout:
        return 'sfx/cashout.wav';
      case Sfx.coin:
        return 'sfx/coin.wav';
      case Sfx.fail:
        return 'sfx/fail.wav';
      case Sfx.levelUp:
        return 'sfx/level_up.wav';
      case Sfx.win:
        return 'sfx/win.mp3';
      case Sfx.drop:
        return 'sfx/drop.mp3';
    }
  }

  Future<void> playBgm(Bgm bgm) async {
    if (_current == bgm && _bgm.state == PlayerState.playing) return;
    _current = bgm;
    if (!_progress.music || !_foreground) return;
    try {
      await _bgm.stop();
      await _bgm.setVolume(_progress.musicVol);
      await _bgm.play(AssetSource(_bgmPath(bgm)));
    } catch (e) {
      debugPrint('AudioService: bgm play failed: $e');
    }
  }

  Future<void> stopBgm() async {
    _current = null;
    try {
      await _bgm.stop();
    } catch (_) {}
  }

  Future<void> playSfx(Sfx sfx) async {
    if (!_progress.sound) return;
    final player = AudioPlayer();
    try {
      await player.setReleaseMode(ReleaseMode.release);
      await player.setVolume(_progress.sfxVol);
      await player.play(AssetSource(_sfxPath(sfx)));
      player.onPlayerComplete.first.then((_) => player.dispose());
    } catch (e) {
      debugPrint('AudioService: sfx failed: $e');
      player.dispose();
    }
  }

  Future<void> vibrate({bool heavy = false}) async {
    if (!_progress.vibration) return;
    if (heavy) {
      await HapticFeedback.heavyImpact();
    } else {
      await HapticFeedback.selectionClick();
    }
  }
}
