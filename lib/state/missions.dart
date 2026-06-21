import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../services/audio_service.dart';
import '../services/storage_service.dart';
import 'game_progress.dart';

enum MissionType {
  placements, // total successful floors today
  climb, // total floors climbed today (same as placements but bigger target)
  cashoutStreak, // cash out N rounds in a row
  reachFloor, // reach floor N in a single round
}

class Mission {
  Mission({
    required this.type,
    required this.target,
    required this.reward,
    this.progress = 0,
    this.claimed = false,
  });

  final MissionType type;
  final int target;
  final int reward;
  int progress;
  bool claimed;

  bool get completed => progress >= target;

  String get title {
    switch (type) {
      case MissionType.placements:
        return 'Place $target floors';
      case MissionType.climb:
        return 'Climb $target floors today';
      case MissionType.cashoutStreak:
        return 'Cash out $target rounds in a row';
      case MissionType.reachFloor:
        return 'Reach floor $target in one round';
    }
  }

  Map<String, dynamic> toJson() => {
        't': type.index,
        'g': target,
        'r': reward,
        'p': progress,
        'c': claimed,
      };

  static Mission fromJson(Map<String, dynamic> j) => Mission(
        type: MissionType.values[j['t'] as int],
        target: j['g'] as int,
        reward: j['r'] as int,
        progress: j['p'] as int,
        claimed: j['c'] as bool,
      );
}

/// Generates and tracks a fresh set of daily missions. Missions reset at local
/// midnight; the active set is deterministic per-day so it survives restarts.
class MissionsController extends ChangeNotifier {
  MissionsController(this._s, this._progress) {
    _load();
  }

  final StorageService _s;
  final GameProgress _progress;

  List<Mission> _missions = [];
  int _cashoutStreak = 0;

  List<Mission> get missions => List.unmodifiable(_missions);
  int get completedCount => _missions.where((m) => m.completed).length;
  int get claimableCount =>
      _missions.where((m) => m.completed && !m.claimed).length;

  void _load() {
    final today = _todayStr();
    if (_s.missionsDate == today && _s.missionsData != null) {
      try {
        final list = (jsonDecode(_s.missionsData!) as List)
            .map((e) => Mission.fromJson(e as Map<String, dynamic>))
            .toList();
        _missions = list;
        return;
      } catch (_) {/* regenerate below */}
    }
    _missions = _generate(today);
    _persist(today);
  }

  List<Mission> _generate(String seedDate) {
    final rnd = math.Random(seedDate.hashCode);
    final pool = <Mission>[
      Mission(type: MissionType.placements, target: 12, reward: 200),
      Mission(type: MissionType.climb, target: 25, reward: 350),
      Mission(type: MissionType.cashoutStreak, target: 3, reward: 300),
      Mission(type: MissionType.reachFloor, target: 8, reward: 250),
      Mission(type: MissionType.placements, target: 20, reward: 320),
      Mission(type: MissionType.reachFloor, target: 12, reward: 450),
    ]..shuffle(rnd);
    return pool.take(3).toList();
  }

  void _persist([String? date]) {
    final d = date ?? _todayStr();
    _s.setMissionsDate(d);
    _s.setMissionsData(jsonEncode(_missions.map((m) => m.toJson()).toList()));
  }

  /// Ensure today's set is current (call when opening the missions screen or
  /// starting a round around midnight).
  void refresh() {
    if (_s.missionsDate != _todayStr()) {
      _missions = _generate(_todayStr());
      _cashoutStreak = 0;
      _persist();
      notifyListeners();
    }
  }

  // --- gameplay events ------------------------------------------------------
  void onFloorPlaced() {
    for (final m in _missions) {
      if (m.type == MissionType.placements || m.type == MissionType.climb) {
        if (!m.completed) m.progress = math.min(m.target, m.progress + 1);
      }
    }
    _persist();
    notifyListeners();
  }

  void onRoundReachedFloor(int floor) {
    for (final m in _missions) {
      if (m.type == MissionType.reachFloor && !m.completed) {
        m.progress = math.max(m.progress, math.min(m.target, floor));
      }
    }
    _persist();
    notifyListeners();
  }

  void onCashout() {
    _cashoutStreak += 1;
    for (final m in _missions) {
      if (m.type == MissionType.cashoutStreak && !m.completed) {
        m.progress = math.min(m.target, _cashoutStreak);
      }
    }
    _persist();
    notifyListeners();
  }

  void onRoundLost() {
    _cashoutStreak = 0;
    for (final m in _missions) {
      if (m.type == MissionType.cashoutStreak && !m.completed) {
        m.progress = 0;
      }
    }
    _persist();
    notifyListeners();
  }

  Future<int> claim(Mission mission) async {
    if (!mission.completed || mission.claimed) return 0;
    mission.claimed = true;
    await _progress.addCoins(mission.reward);
    AudioService.sfx(Sfx.coin);
    _persist();
    notifyListeners();
    return mission.reward;
  }

  static String _todayStr() {
    final d = DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }
}
