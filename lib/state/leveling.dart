/// Pure functions describing the XP → level curve. Level 1 starts at 0 XP and
/// each subsequent level costs a bit more, giving a smooth progression ramp.
class Leveling {
  Leveling._();

  static const int maxLevel = 60;

  /// XP required for one step from [level] to [level]+1.
  static int _stepCost(int level) => 60 + (level - 1) * 45;

  /// Total cumulative XP required to *reach* [level] (level >= 1).
  static int totalXpForLevel(int level) {
    var total = 0;
    for (var l = 1; l < level; l++) {
      total += _stepCost(l);
    }
    return total;
  }

  static int levelForXp(int xp) {
    var level = 1;
    while (level < maxLevel && xp >= totalXpForLevel(level + 1)) {
      level++;
    }
    return level;
  }

  /// XP accumulated inside the current level (0..[xpForLevelSpan]).
  static int xpIntoLevel(int xp) {
    final lvl = levelForXp(xp);
    return xp - totalXpForLevel(lvl);
  }

  /// XP span of the current level (cost from current to next).
  static int xpSpan(int xp) {
    final lvl = levelForXp(xp);
    if (lvl >= maxLevel) return 1;
    return totalXpForLevel(lvl + 1) - totalXpForLevel(lvl);
  }

  /// Fractional progress 0..1 through the current level.
  static double progress(int xp) {
    final span = xpSpan(xp);
    if (span <= 0) return 1;
    return (xpIntoLevel(xp) / span).clamp(0.0, 1.0);
  }

  /// Coins granted when the player reaches [level].
  static int levelReward(int level) => 100 + level * 50;
}
