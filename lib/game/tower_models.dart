import 'dart:ui';

/// High-level state of the active round.
enum RoundStatus {
  /// No round in progress — the bet bar is shown.
  idle,

  /// Crane is swinging a block; waiting for the player to tap BUILD.
  swinging,

  /// A block has been released and is animating down.
  dropping,

  /// Player cashed out — round won.
  cashedOut,

  /// Player missed the window — round lost.
  busted,
}

/// A block that has been successfully placed into the tower.
class PlacedBlock {
  PlacedBlock({
    required this.skin,
    required this.centerX,
    required this.topY,
    required this.width,
    required this.height,
    this.tilt = 0,
  });

  final int skin;
  final double centerX;
  final double topY;
  final double width;
  final double height;

  /// Small landing wobble that decays to 0 for a hand-stacked feel.
  double tilt;

  double get centerY => topY + height / 2;
}

/// The block currently in free-fall after a BUILD tap.
class FallingBlock {
  FallingBlock({
    required this.skin,
    required this.x,
    required this.y,
    required this.vy,
    required this.width,
    required this.height,
    required this.landingCenterY,
    required this.isMiss,
    this.vx = 0,
    this.angle = 0,
    this.angVel = 0,
  });

  final int skin;
  double x;
  double y; // centre Y
  double vy;
  double vx;
  double angle;
  double angVel;
  final double width;
  final double height;
  final double landingCenterY;
  final bool isMiss;
}

/// A lightweight particle for dust puffs / sparkles / debris.
class Particle {
  Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.size,
    required this.color,
    this.gravity = 0,
    this.shrink = true,
    this.soft = false,
  });

  double x;
  double y;
  double vx;
  double vy;
  double life;
  final double maxLife = 1.0;
  double size;
  final Color color;
  final double gravity;
  final bool shrink;

  /// Soft (blurred) puff — used for dust/smoke clouds.
  final bool soft;
}

/// A floating "+x.xx" or "PERFECT!" text popup in world space.
class FloatingText {
  FloatingText({
    required this.text,
    required this.x,
    required this.y,
    required this.color,
    this.life = 1.0,
  });

  final String text;
  double x;
  double y;
  final Color color;
  double life;
}
