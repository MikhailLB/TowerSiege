import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/app_theme.dart';

/// Difficulty tiers. Higher tiers swing the crane faster, give a narrower
/// landing window (less margin for a sloppy tap) and reward each floor with a
/// steeper multiplier — exactly the risk/reward dial from the design brief.
enum Difficulty { easy, normal, hard, insane }

class DifficultySpec {
  const DifficultySpec({
    required this.tier,
    required this.label,
    required this.color,
    required this.craneHalfPeriod,
    required this.craneSpeedUpPerFloor,
    required this.minHalfPeriod,
    required this.survivalProb,
    required this.multMin,
    required this.multMax,
  });

  final Difficulty tier;
  final String label;
  final Color color;

  /// Seconds for the crane to travel from one side to the other at floor 0.
  final double craneHalfPeriod;
  final double craneSpeedUpPerFloor;
  final double minHalfPeriod;

  /// Probability (0..1) that a floor "survives" when BUILD is tapped. This is
  /// the whole game of chance now — there is no aim/timing window. Lower =
  /// riskier.
  final double survivalProb;

  /// Each surviving floor rolls its OWN random multiplier in [multMin, multMax]
  /// (e.g. x0.9, x2.5 …). That per-floor value is what's shown big + in the
  /// Results list; the cumulative payout multiplier is the product of them.
  /// Higher difficulty = bigger (and swingier) rolls, but lower survival.
  final double multMin;
  final double multMax;

  /// Roll a fresh per-floor multiplier (rounded to 2 decimals).
  double rollFloorMultiplier(math.Random rng) {
    final g = multMin + rng.nextDouble() * (multMax - multMin);
    return (g * 100).round() / 100;
  }

  /// Crane half-period at a given floor (clamped so it never gets impossible).
  double halfPeriodAt(int floor) {
    final v = craneHalfPeriod - floor * craneSpeedUpPerFloor;
    return math.max(minHalfPeriod, v);
  }

  static const specs = <Difficulty, DifficultySpec>{
    Difficulty.easy: DifficultySpec(
      tier: Difficulty.easy,
      label: 'Easy',
      color: AppColors.green,
      craneHalfPeriod: 1.55,
      craneSpeedUpPerFloor: 0.03,
      minHalfPeriod: 0.75,
      survivalProb: 0.88,
      multMin: 0.85,
      multMax: 1.45,
    ),
    Difficulty.normal: DifficultySpec(
      tier: Difficulty.normal,
      label: 'Normal',
      color: AppColors.blue,
      craneHalfPeriod: 1.2,
      craneSpeedUpPerFloor: 0.04,
      minHalfPeriod: 0.6,
      survivalProb: 0.775,
      multMin: 0.7,
      multMax: 1.95,
    ),
    Difficulty.hard: DifficultySpec(
      tier: Difficulty.hard,
      label: 'Hard',
      color: AppColors.hazard,
      craneHalfPeriod: 0.92,
      craneSpeedUpPerFloor: 0.05,
      minHalfPeriod: 0.48,
      survivalProb: 0.625,
      multMin: 0.6,
      multMax: 2.7,
    ),
    Difficulty.insane: DifficultySpec(
      tier: Difficulty.insane,
      label: 'Insane',
      color: AppColors.danger,
      craneHalfPeriod: 0.66,
      craneSpeedUpPerFloor: 0.06,
      minHalfPeriod: 0.38,
      survivalProb: 0.485,
      multMin: 0.5,
      multMax: 3.8,
    ),
  };

  static DifficultySpec of(Difficulty d) => specs[d]!;
  static DifficultySpec byIndex(int i) =>
      of(Difficulty.values[i.clamp(0, Difficulty.values.length - 1)]);
}
