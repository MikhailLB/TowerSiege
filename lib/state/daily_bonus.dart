import 'package:flutter/foundation.dart';

import '../services/audio_service.dart';
import '../services/storage_service.dart';
import 'game_progress.dart';

/// Daily login reward with a 7-day escalating streak. Missing a day resets the
/// streak back to day 1.
class DailyBonus extends ChangeNotifier {
  DailyBonus(this._s, this._progress)
      : _streak = _s.dailyStreak,
        _lastClaim = _s.dailyLastClaim;

  final StorageService _s;
  final GameProgress _progress;

  int _streak;
  String? _lastClaim;

  /// Coin rewards for day 1..7 of the streak.
  static const rewards = <int>[100, 150, 200, 300, 450, 700, 1200];

  int get streak => _streak;

  /// 0-based index into [rewards] for the *next* claimable day.
  int get nextDayIndex {
    if (_lastClaim == null) return 0;
    // If the streak continues today it advances; if broken it restarts at 0.
    final continues = _isYesterday(_lastClaim!) || _isToday(_lastClaim!);
    if (!continues) return 0;
    return _streak % rewards.length;
  }

  int get nextReward => rewards[nextDayIndex];

  bool get canClaim => _lastClaim == null || !_isToday(_lastClaim!);

  Future<int> claim() async {
    if (!canClaim) return 0;
    final continues = _lastClaim != null && _isYesterday(_lastClaim!);
    _streak = continues ? _streak + 1 : 1;
    final dayIndex = (_streak - 1) % rewards.length;
    final reward = rewards[dayIndex];
    _lastClaim = _todayStr();
    await _s.setDailyStreak(_streak);
    await _s.setDailyLastClaim(_lastClaim!);
    await _progress.addCoins(reward);
    AudioService.sfx(Sfx.coin);
    notifyListeners();
    return reward;
  }

  // --- date helpers ---------------------------------------------------------
  static String _fmt(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  String _todayStr() => _fmt(DateTime.now());

  bool _isToday(String s) => s == _todayStr();

  bool _isYesterday(String s) =>
      s == _fmt(DateTime.now().subtract(const Duration(days: 1)));
}
