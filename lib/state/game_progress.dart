import 'package:flutter/foundation.dart';

import '../game/game_config.dart';
import '../game/difficulty.dart';
import '../services/storage_service.dart';
import 'leveling.dart';

/// Result of awarding XP — lets the UI surface a level-up celebration.
class LevelUpResult {
  const LevelUpResult({
    required this.leveledUp,
    required this.newLevel,
    required this.coinReward,
    required this.unlockedSkins,
  });

  final bool leveledUp;
  final int newLevel;
  final int coinReward;
  final List<int> unlockedSkins;
}

/// Authoritative, observable mirror of persisted player state. Every screen
/// reads from the single global [GameProgress] instance and rebuilds on
/// [notifyListeners].
class GameProgress extends ChangeNotifier {
  GameProgress(this._s)
      : _coins = _s.coins,
        _xp = _s.xp,
        _bestWin = _s.bestWin,
        _bestHeight = _s.bestHeight,
        _bestStreak = _s.bestStreak,
        _roundsPlayed = _s.roundsPlayed,
        _ownedSkins = _s.ownedSkins,
        _selectedSkin = _s.selectedSkin,
        _ownedThemes = _s.ownedThemes,
        _selectedTheme = _s.selectedTheme,
        _difficulty = _s.difficulty,
        _lastBet = _s.lastBet,
        _sound = _s.sound,
        _music = _s.music,
        _vibration = _s.vibration,
        _musicVol = _s.musicVol,
        _sfxVol = _s.sfxVol;

  final StorageService _s;

  int _coins;
  int _xp;
  int _bestWin;
  int _bestHeight;
  int _bestStreak;
  int _roundsPlayed;
  List<int> _ownedSkins;
  int _selectedSkin;
  List<int> _ownedThemes;
  int _selectedTheme;
  int _difficulty;
  int _lastBet;
  bool _sound;
  bool _music;
  bool _vibration;
  double _musicVol;
  double _sfxVol;

  int get coins => _coins;
  int get xp => _xp;
  int get level => Leveling.levelForXp(_xp);
  double get levelProgress => Leveling.progress(_xp);
  int get xpIntoLevel => Leveling.xpIntoLevel(_xp);
  int get xpSpan => Leveling.xpSpan(_xp);

  int get bestWin => _bestWin;
  int get bestHeight => _bestHeight;
  int get bestStreak => _bestStreak;
  int get roundsPlayed => _roundsPlayed;

  List<int> get ownedSkins => List.unmodifiable(_ownedSkins);
  int get selectedSkin => _selectedSkin;
  List<int> get ownedThemes => List.unmodifiable(_ownedThemes);
  int get selectedTheme => _selectedTheme;

  Difficulty get difficulty => Difficulty.values[_difficulty];
  int get lastBet => _lastBet;

  bool get sound => _sound;
  bool get music => _music;
  bool get vibration => _vibration;
  double get musicVol => _musicVol;
  double get sfxVol => _sfxVol;

  // --- Economy --------------------------------------------------------------
  Future<void> addCoins(int amount) async {
    if (amount <= 0) return;
    _coins += amount;
    await _s.setCoins(_coins);
    notifyListeners();
  }

  Future<bool> spendCoins(int amount) async {
    if (amount <= 0 || _coins < amount) return false;
    _coins -= amount;
    await _s.setCoins(_coins);
    notifyListeners();
    return true;
  }

  /// Directly set the balance (used when a round resolves: bet was already
  /// debited, this credits any payout).
  Future<void> setCoins(int value) async {
    _coins = value < 0 ? 0 : value;
    await _s.setCoins(_coins);
    notifyListeners();
  }

  // --- XP / levels ----------------------------------------------------------
  Future<LevelUpResult> addXp(int amount) async {
    if (amount <= 0) {
      return const LevelUpResult(
          leveledUp: false, newLevel: 0, coinReward: 0, unlockedSkins: []);
    }
    final before = level;
    _xp += amount;
    await _s.setXp(_xp);
    final after = level;

    var coinReward = 0;
    final unlocked = <int>[];
    if (after > before) {
      for (var l = before + 1; l <= after; l++) {
        coinReward += Leveling.levelReward(l);
        // Every other level beyond 1 hands out the next locked skin for free.
        for (final skin in _skinsUnlockedAtLevel(l)) {
          if (!_ownedSkins.contains(skin)) {
            _ownedSkins = [..._ownedSkins, skin]..sort();
            unlocked.add(skin);
          }
        }
      }
      if (unlocked.isNotEmpty) {
        await _s.setOwnedSkins(_ownedSkins);
      }
      if (coinReward > 0) {
        _coins += coinReward;
        await _s.setCoins(_coins);
      }
    }
    notifyListeners();
    return LevelUpResult(
      leveledUp: after > before,
      newLevel: after,
      coinReward: coinReward,
      unlockedSkins: unlocked,
    );
  }

  List<int> _skinsUnlockedAtLevel(int level) {
    switch (level) {
      case 2:
        return const [2];
      case 4:
        return const [3];
      case 7:
        return const [4];
      default:
        return const [];
    }
  }

  // --- Stats ----------------------------------------------------------------
  Future<void> recordRound({
    required int payout,
    required int height,
    required int streak,
  }) async {
    _roundsPlayed += 1;
    await _s.setRoundsPlayed(_roundsPlayed);
    if (payout > _bestWin) {
      _bestWin = payout;
      await _s.setBestWin(_bestWin);
    }
    if (height > _bestHeight) {
      _bestHeight = height;
      await _s.setBestHeight(_bestHeight);
    }
    if (streak > _bestStreak) {
      _bestStreak = streak;
      await _s.setBestStreak(_bestStreak);
    }
    notifyListeners();
  }

  // --- Cosmetics ------------------------------------------------------------
  bool ownsSkin(int skin) => _ownedSkins.contains(skin);

  Future<bool> buySkin(int skin, int price) async {
    if (_ownedSkins.contains(skin)) return true;
    if (!await spendCoins(price)) return false;
    _ownedSkins = [..._ownedSkins, skin]..sort();
    await _s.setOwnedSkins(_ownedSkins);
    notifyListeners();
    return true;
  }

  Future<void> unlockSkin(int skin) async {
    if (_ownedSkins.contains(skin)) return;
    _ownedSkins = [..._ownedSkins, skin]..sort();
    await _s.setOwnedSkins(_ownedSkins);
    notifyListeners();
  }

  Future<void> selectSkin(int skin) async {
    _selectedSkin = skin;
    await _s.setSelectedSkin(skin);
    notifyListeners();
  }

  bool ownsTheme(int id) => _ownedThemes.contains(id);

  Future<bool> buyTheme(TowerTheme theme) async {
    if (_ownedThemes.contains(theme.id)) return true;
    if (level < theme.unlockLevel) return false;
    if (!await spendCoins(theme.price)) return false;
    _ownedThemes = [..._ownedThemes, theme.id]..sort();
    await _s.setOwnedThemes(_ownedThemes);
    notifyListeners();
    return true;
  }

  Future<void> selectTheme(int id) async {
    if (!_ownedThemes.contains(id)) return;
    _selectedTheme = id;
    await _s.setSelectedTheme(id);
    notifyListeners();
  }

  // --- Preferences ----------------------------------------------------------
  Future<void> setDifficulty(Difficulty d) async {
    _difficulty = d.index;
    await _s.setDifficulty(_difficulty);
    notifyListeners();
  }

  Future<void> setLastBet(int bet) async {
    _lastBet = bet;
    await _s.setLastBet(bet);
    notifyListeners();
  }

  Future<void> setSound(bool v) async {
    _sound = v;
    await _s.setSound(v);
    notifyListeners();
  }

  Future<void> setMusic(bool v) async {
    _music = v;
    await _s.setMusic(v);
    notifyListeners();
  }

  Future<void> setVibration(bool v) async {
    _vibration = v;
    await _s.setVibration(v);
    notifyListeners();
  }

  Future<void> setMusicVol(double v) async {
    _musicVol = v.clamp(0.0, 1.0);
    await _s.setMusicVol(_musicVol);
    notifyListeners();
  }

  Future<void> setSfxVol(double v) async {
    _sfxVol = v.clamp(0.0, 1.0);
    await _s.setSfxVol(_sfxVol);
    notifyListeners();
  }
}
