import 'package:flutter/painting.dart';

/// Static gameplay tuning. The world is described in abstract "units"; the
/// renderer maps [worldWidth] units onto the available pixel width so the
/// layout is resolution-independent. Y grows downward; the tower grows upward
/// (decreasing Y), matching a hanging-crane mental model.
class GameConfig {
  GameConfig._();

  /// How many horizontal units fit across the playfield. A wider world means
  /// the same block footprint occupies less of the screen — tuned so the tower
  /// reads ~25% smaller than the first pass (closer to the reference scale).
  static const double worldWidth = 12.0;

  /// A block's footprint. Width is fixed so the alignment maths is uniform;
  /// each skin's height is derived from its own aspect at render time, clamped
  /// to [minBlockAspect].. [maxBlockAspect].
  static const double blockWidth = 4.7;
  static const double minBlockAspect = 0.72; // h/w
  static const double maxBlockAspect = 1.12;

  /// The painted base ("Tower Siege" store) the first floor lands on.
  static const double baseWidth = 5.3;
  static const double baseHeight = 4.6;

  /// Crane horizontal travel amplitude (centre offset from world centre).
  static const double craneAmplitude = 2.05;

  /// Vertical gap between the hanging block's bottom and the current tower top.
  static const double hangGapAboveTop = 1.15;

  /// The hook sprite is anchored this many units above the camera centre so it
  /// reads as a crane reaching down from off-screen.
  static const double hookAnchorAboveCamera = 7.2;
  static const double hookHeight = 4.4;

  /// Falling block kinematics (units/sec^2 and start speed).
  static const double dropGravity = 70.0;
  static const double dropStartSpeed = 6.0;

  /// Camera keeps the tower top this far below the screen centre and lerps
  /// toward its target.
  static const double cameraOffsetBelowCenter = 1.6;
  static const double cameraLerp = 6.0;

  /// World Y of the ground line and the base block's top.
  static const double groundY = 7.6;
  static double get baseTopY => groundY - baseHeight;

  /// Visual: how far (units) a missed block slides/topples before it's gone.
  static const double missFallDepth = 16.0;

  /// Bet limits.
  static const int minBet = 10;
  static const int maxBet = 100000;
  static const List<int> quickBets = [50, 100, 250, 500];

  /// XP earned per successful floor and per cashout.
  static const int xpPerFloor = 6;
  static const int xpPerCashout = 14;
}

/// Visual theme for the playfield background (unlockable in the shop).
class TowerTheme {
  const TowerTheme({
    required this.id,
    required this.name,
    required this.skyTop,
    required this.skyBottom,
    required this.price,
    required this.unlockLevel,
  });

  final int id;
  final String name;
  final Color skyTop;
  final Color skyBottom;
  final int price; // 0 == free / default
  final int unlockLevel;

  static const all = <TowerTheme>[
    TowerTheme(
      id: 0,
      name: 'Daylight',
      skyTop: Color(0xFF8FC6E4),
      skyBottom: Color(0xFFD3ECF5),
      price: 0,
      unlockLevel: 0,
    ),
    TowerTheme(
      id: 1,
      name: 'Sunset',
      skyTop: Color(0xFFF7B267),
      skyBottom: Color(0xFFF4845F),
      price: 1500,
      unlockLevel: 0,
    ),
    TowerTheme(
      id: 2,
      name: 'Dusk',
      skyTop: Color(0xFF5B6CA8),
      skyBottom: Color(0xFFB18FCF),
      price: 3000,
      unlockLevel: 3,
    ),
    TowerTheme(
      id: 3,
      name: 'Midnight',
      skyTop: Color(0xFF1E2A4A),
      skyBottom: Color(0xFF3C5078),
      price: 6000,
      unlockLevel: 6,
    ),
  ];

  static TowerTheme byId(int id) =>
      all.firstWhere((t) => t.id == id, orElse: () => all.first);
}
