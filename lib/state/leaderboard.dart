import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../services/storage_service.dart';

enum LeaderboardMetric { height, winnings, streak }

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.name,
    required this.value,
    required this.isPlayer,
  });

  final String name;
  final int value;
  final bool isPlayer;
}

/// Offline weekly leaderboard. Without a backend we seed a believable field of
/// rival "players" deterministically from the ISO-week number, then drop the
/// real player's weekly bests into the ranking. The field reshuffles each week
/// and the player's weekly bests reset, mimicking a seasonal board.
class Leaderboard extends ChangeNotifier {
  Leaderboard(this._s) {
    _ensureWeek();
  }

  final StorageService _s;

  static const _botNames = <String>[
    'BrickMason', 'SkyCrane', 'TallTim', 'NeoBuilder', 'AceStacker',
    'LunaLift', 'MaxFloors', 'Vertigo', 'IronHook', 'CashKing',
    'PixelPaul', 'TowerGod', 'RiskyRae', 'SteadyHand', 'BoomBuild',
    'ClutchCleo', 'HighRoller', 'ZenStack', 'MrCashout', 'GravityKid',
  ];

  int get _currentWeek => DateTime.now().millisecondsSinceEpoch ~/
      (7 * 24 * 60 * 60 * 1000);

  int get playerHeight => _s.lbHeight;
  int get playerWinnings => _s.lbWinnings;
  int get playerStreak => _s.lbStreak;

  void _ensureWeek() {
    if (_s.lbWeek != _currentWeek) {
      _s.setLbWeek(_currentWeek);
      _s.setLbHeight(0);
      _s.setLbWinnings(0);
      _s.setLbStreak(0);
    }
  }

  Future<void> recordRound({
    required int height,
    required int winnings,
    required int streak,
  }) async {
    _ensureWeek();
    if (height > _s.lbHeight) await _s.setLbHeight(height);
    if (winnings > _s.lbWinnings) await _s.setLbWinnings(winnings);
    if (streak > _s.lbStreak) await _s.setLbStreak(streak);
    notifyListeners();
  }

  int _playerValue(LeaderboardMetric m) {
    switch (m) {
      case LeaderboardMetric.height:
        return _s.lbHeight;
      case LeaderboardMetric.winnings:
        return _s.lbWinnings;
      case LeaderboardMetric.streak:
        return _s.lbStreak;
    }
  }

  List<LeaderboardEntry> ranking(LeaderboardMetric metric) {
    final rnd = math.Random(_currentWeek * 31 + metric.index);
    final names = [..._botNames]..shuffle(rnd);
    final bots = names.take(14).map((name) {
      final int value;
      switch (metric) {
        case LeaderboardMetric.height:
          value = 6 + rnd.nextInt(40);
          break;
        case LeaderboardMetric.winnings:
          value = 500 + rnd.nextInt(45000);
          break;
        case LeaderboardMetric.streak:
          value = 3 + rnd.nextInt(28);
          break;
      }
      return LeaderboardEntry(name: name, value: value, isPlayer: false);
    }).toList();

    final entries = [
      ...bots,
      LeaderboardEntry(
        name: 'You',
        value: _playerValue(metric),
        isPlayer: true,
      ),
    ]..sort((a, b) => b.value.compareTo(a.value));
    return entries;
  }

  int playerRank(LeaderboardMetric metric) {
    final list = ranking(metric);
    return list.indexWhere((e) => e.isPlayer) + 1;
  }

  /// Days remaining until the weekly reset.
  int get daysLeftInSeason {
    final now = DateTime.now();
    final weekday = now.weekday; // 1 = Mon .. 7 = Sun
    return 8 - weekday; // resets Monday
  }
}
