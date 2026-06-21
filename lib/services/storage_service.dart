import 'package:shared_preferences/shared_preferences.dart';

/// Thin persistence layer over [SharedPreferences]. All higher-level state
/// objects ([GameProgress], daily bonus, missions, leaderboard) read/write
/// through this so key strings live in exactly one place.
class StorageService {
  StorageService._(this._prefs);

  final SharedPreferences _prefs;

  // Economy / progression
  static const _kCoins = 'ts_coins';
  static const _kXp = 'ts_xp';
  static const _kFirstRun = 'ts_first_run_done';

  // Stats
  static const _kBestWin = 'ts_best_win';
  static const _kBestHeight = 'ts_best_height';
  static const _kBestStreak = 'ts_best_streak';
  static const _kRoundsPlayed = 'ts_rounds_played';

  // Cosmetics
  static const _kOwnedSkins = 'ts_owned_skins';
  static const _kSelectedSkin = 'ts_selected_skin';
  static const _kOwnedThemes = 'ts_owned_themes';
  static const _kSelectedTheme = 'ts_selected_theme';

  // Preferences
  static const _kDifficulty = 'ts_difficulty';
  static const _kLastBet = 'ts_last_bet';
  static const _kSound = 'ts_sound';
  static const _kMusic = 'ts_music';
  static const _kVibration = 'ts_vibration';
  static const _kMusicVol = 'ts_music_vol';
  static const _kSfxVol = 'ts_sfx_vol';

  // Daily bonus
  static const _kDailyLastClaim = 'ts_daily_last_claim'; // yyyy-mm-dd
  static const _kDailyStreak = 'ts_daily_streak';

  // Missions
  static const _kMissionsDate = 'ts_missions_date';
  static const _kMissionsData = 'ts_missions_data'; // encoded

  // Leaderboard
  static const _kLbWeek = 'ts_lb_week';
  static const _kLbHeight = 'ts_lb_week_height';
  static const _kLbWinnings = 'ts_lb_week_winnings';
  static const _kLbStreak = 'ts_lb_week_streak';

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    final s = StorageService._(prefs);
    await s._seed();
    return s;
  }

  Future<void> _seed() async {
    if (!_prefs.containsKey(_kFirstRun)) {
      await _prefs.setInt(_kCoins, 1000);
      await _prefs.setStringList(_kOwnedSkins, ['1']);
      await _prefs.setInt(_kSelectedSkin, 0); // 0 = rotate through owned
      await _prefs.setStringList(_kOwnedThemes, ['0']);
      await _prefs.setInt(_kSelectedTheme, 0);
      await _prefs.setInt(_kDifficulty, 0);
      await _prefs.setInt(_kLastBet, 100);
      await _prefs.setBool(_kSound, true);
      await _prefs.setBool(_kMusic, true);
      await _prefs.setBool(_kVibration, true);
      await _prefs.setDouble(_kMusicVol, 0.55);
      await _prefs.setDouble(_kSfxVol, 0.85);
      await _prefs.setBool(_kFirstRun, true);
    }
  }

  // --- Economy --------------------------------------------------------------
  int get coins => _prefs.getInt(_kCoins) ?? 1000;
  Future<void> setCoins(int v) => _prefs.setInt(_kCoins, v);

  int get xp => _prefs.getInt(_kXp) ?? 0;
  Future<void> setXp(int v) => _prefs.setInt(_kXp, v);

  // --- Stats ----------------------------------------------------------------
  int get bestWin => _prefs.getInt(_kBestWin) ?? 0;
  Future<void> setBestWin(int v) => _prefs.setInt(_kBestWin, v);

  int get bestHeight => _prefs.getInt(_kBestHeight) ?? 0;
  Future<void> setBestHeight(int v) => _prefs.setInt(_kBestHeight, v);

  int get bestStreak => _prefs.getInt(_kBestStreak) ?? 0;
  Future<void> setBestStreak(int v) => _prefs.setInt(_kBestStreak, v);

  int get roundsPlayed => _prefs.getInt(_kRoundsPlayed) ?? 0;
  Future<void> setRoundsPlayed(int v) => _prefs.setInt(_kRoundsPlayed, v);

  // --- Cosmetics ------------------------------------------------------------
  List<int> get ownedSkins =>
      (_prefs.getStringList(_kOwnedSkins) ?? const ['1'])
          .map(int.parse)
          .toList()
        ..sort();
  Future<void> setOwnedSkins(List<int> v) =>
      _prefs.setStringList(_kOwnedSkins, v.map((e) => '$e').toList());

  int get selectedSkin => _prefs.getInt(_kSelectedSkin) ?? 0;
  Future<void> setSelectedSkin(int v) => _prefs.setInt(_kSelectedSkin, v);

  List<int> get ownedThemes =>
      (_prefs.getStringList(_kOwnedThemes) ?? const ['0'])
          .map(int.parse)
          .toList()
        ..sort();
  Future<void> setOwnedThemes(List<int> v) =>
      _prefs.setStringList(_kOwnedThemes, v.map((e) => '$e').toList());

  int get selectedTheme => _prefs.getInt(_kSelectedTheme) ?? 0;
  Future<void> setSelectedTheme(int v) => _prefs.setInt(_kSelectedTheme, v);

  // --- Preferences ----------------------------------------------------------
  int get difficulty => _prefs.getInt(_kDifficulty) ?? 0;
  Future<void> setDifficulty(int v) => _prefs.setInt(_kDifficulty, v);

  int get lastBet => _prefs.getInt(_kLastBet) ?? 100;
  Future<void> setLastBet(int v) => _prefs.setInt(_kLastBet, v);

  bool get sound => _prefs.getBool(_kSound) ?? true;
  Future<void> setSound(bool v) => _prefs.setBool(_kSound, v);

  bool get music => _prefs.getBool(_kMusic) ?? true;
  Future<void> setMusic(bool v) => _prefs.setBool(_kMusic, v);

  bool get vibration => _prefs.getBool(_kVibration) ?? true;
  Future<void> setVibration(bool v) => _prefs.setBool(_kVibration, v);

  double get musicVol => _prefs.getDouble(_kMusicVol) ?? 0.55;
  Future<void> setMusicVol(double v) => _prefs.setDouble(_kMusicVol, v);

  double get sfxVol => _prefs.getDouble(_kSfxVol) ?? 0.85;
  Future<void> setSfxVol(double v) => _prefs.setDouble(_kSfxVol, v);

  // --- Daily bonus ----------------------------------------------------------
  String? get dailyLastClaim => _prefs.getString(_kDailyLastClaim);
  Future<void> setDailyLastClaim(String v) =>
      _prefs.setString(_kDailyLastClaim, v);

  int get dailyStreak => _prefs.getInt(_kDailyStreak) ?? 0;
  Future<void> setDailyStreak(int v) => _prefs.setInt(_kDailyStreak, v);

  // --- Missions -------------------------------------------------------------
  String? get missionsDate => _prefs.getString(_kMissionsDate);
  Future<void> setMissionsDate(String v) => _prefs.setString(_kMissionsDate, v);

  String? get missionsData => _prefs.getString(_kMissionsData);
  Future<void> setMissionsData(String v) =>
      _prefs.setString(_kMissionsData, v);

  // --- Leaderboard ----------------------------------------------------------
  int get lbWeek => _prefs.getInt(_kLbWeek) ?? -1;
  Future<void> setLbWeek(int v) => _prefs.setInt(_kLbWeek, v);

  int get lbHeight => _prefs.getInt(_kLbHeight) ?? 0;
  Future<void> setLbHeight(int v) => _prefs.setInt(_kLbHeight, v);

  int get lbWinnings => _prefs.getInt(_kLbWinnings) ?? 0;
  Future<void> setLbWinnings(int v) => _prefs.setInt(_kLbWinnings, v);

  int get lbStreak => _prefs.getInt(_kLbStreak) ?? 0;
  Future<void> setLbStreak(int v) => _prefs.setInt(_kLbStreak, v);
}
