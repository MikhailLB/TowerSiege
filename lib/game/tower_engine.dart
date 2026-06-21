import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../app/app_theme.dart';
import '../services/audio_service.dart';
import 'difficulty.dart';
import 'game_config.dart';
import 'image_store.dart';
import 'tower_models.dart';

/// Immutable snapshot of everything the Flutter HUD needs. Pushed through a
/// [ValueNotifier] so the overlay widgets rebuild only when a discrete value
/// changes (not every animation frame).
@immutable
class HudData {
  const HudData({
    required this.status,
    required this.floor,
    required this.multiplier,
    required this.lastFloorMult,
    required this.potentialWin,
    required this.bet,
    required this.canCashout,
    required this.history,
    required this.lastWasPerfect,
    required this.resultReady,
  });

  final RoundStatus status;
  final int floor;
  final double multiplier;
  final double lastFloorMult;
  final int potentialWin;
  final int bet;
  final bool canCashout;
  final List<double> history;
  final bool lastWasPerfect;

  /// True once the win/bust result panel should be shown (after a short delay
  /// so the big "x0" / "x2.10" headline can play first).
  final bool resultReady;

  static const empty = HudData(
    status: RoundStatus.idle,
    floor: 0,
    multiplier: 0,
    lastFloorMult: 0,
    potentialWin: 0,
    bet: 0,
    canCashout: false,
    history: [],
    lastWasPerfect: false,
    resultReady: false,
  );
}

/// Deterministic, physics-light game loop for Tower Siege. The crane swings a
/// block horizontally; a BUILD tap drops it; if it lands within the
/// difficulty's window the floor counts and the multiplier compounds. A miss
/// busts the round. Drives a [CustomPainter] via [notifyListeners] and feeds
/// the HUD through [hud].
class TowerEngine extends ChangeNotifier {
  TowerEngine({
    required this.images,
    required this.skinPicker,
    required DifficultySpec spec,
  }) : _spec = spec {
    _activeSkin = skinPicker();
    _cameraY = GameConfig.baseTopY - GameConfig.cameraOffsetBelowCenter;
  }

  final ImageStore images;
  final int Function() skinPicker;
  DifficultySpec _spec;

  final math.Random _rand = math.Random();

  // HUD channel
  final ValueNotifier<HudData> hud = ValueNotifier(HudData.empty);

  // Round state
  RoundStatus _status = RoundStatus.idle;
  int _bet = 0;
  int _floor = 0;
  final List<double> _history = [];
  final List<PlacedBlock> _placed = [];
  FallingBlock? _falling;
  bool _resultReady = false;

  /// Cumulative product of floor rolls (drives the payout).
  double _multiplier = 0;

  /// The latest floor's own rolled multiplier (drives the big headline).
  double _floorMult = 0;

  // Crane
  double _phase = 0;
  int _activeSkin = 1;
  double _lastReleaseX = 0;

  // Camera + ambience
  double _cameraY = 0;
  double _cloudPhase = 0;
  double _shake = 0;

  // FX
  final List<Particle> _particles = [];
  final List<FloatingText> _floats = [];

  // Callbacks for meta systems (set by the screen).
  void Function(int floor)? onFloorPlaced;
  void Function(int floor)? onBust;
  void Function(int floor, int payout)? onCashout;

  // --- getters for the painter ---------------------------------------------
  RoundStatus get status => _status;
  DifficultySpec get spec => _spec;
  double get cameraY => _cameraY;
  double get cloudPhase => _cloudPhase;
  double get shake => _shake;
  int get floor => _floor;
  List<PlacedBlock> get placed => _placed;
  FallingBlock? get falling => _falling;
  List<Particle> get particles => _particles;
  List<FloatingText> get floats => _floats;

  double get towerTopY =>
      _placed.isEmpty ? GameConfig.baseTopY : _placed.last.topY;

  bool get hasHangingBlock =>
      _status == RoundStatus.idle || _status == RoundStatus.swinging;

  int get activeSkin => _activeSkin;
  double get activeHeight => images.blockHeight(_activeSkin);
  double get craneX =>
      hasHangingBlock ? math.sin(_phase) * GameConfig.craneAmplitude : _lastReleaseX;
  double get hangingCenterY =>
      towerTopY - GameConfig.hangGapAboveTop - activeHeight / 2;

  double get _halfPeriod => _spec.halfPeriodAt(_floor);

  /// Cumulative payout multiplier (product of every surviving floor's roll).
  double get multiplier => _multiplier;

  /// The most recent floor's own rolled multiplier (the big headline value).
  double get lastFloorMult => _floorMult;

  int get potentialWin => (_bet * _multiplier).floor();

  // --- control --------------------------------------------------------------
  void setSpec(DifficultySpec spec) {
    _spec = spec;
    _pushHud();
  }

  /// Begin a fresh round with [bet] already affordable. The bet is debited by
  /// the screen before calling this. Immediately drops the first block using
  /// the crane's current position.
  void startRound(int bet) {
    if (_status != RoundStatus.idle) return;
    _bet = bet;
    _floor = 0;
    _multiplier = 0;
    _floorMult = 0;
    _history.clear();
    _placed.clear();
    _particles.clear();
    _floats.clear();
    _falling = null;
    _cameraY = GameConfig.baseTopY - GameConfig.cameraOffsetBelowCenter;
    _status = RoundStatus.swinging;
    _drop();
  }

  /// BUILD tap. From [RoundStatus.swinging] this drops the current block.
  void build() {
    if (_status != RoundStatus.swinging) return;
    _drop();
  }

  void _drop() {
    final x = craneX;
    final skin = _activeSkin;
    final height = images.blockHeight(skin);
    _lastReleaseX = x;

    // Pure chance — no aim/timing window. The difficulty's survival
    // probability alone decides whether this floor holds. A miss busts the
    // round; a survive snaps the block onto the (centred) tower.
    final survive = _rand.nextDouble() <= _spec.survivalProb;

    final landingCenterY = towerTopY - height / 2;
    _falling = FallingBlock(
      skin: skin,
      x: x,
      y: hangingCenterY,
      vy: GameConfig.dropStartSpeed,
      width: GameConfig.blockWidth,
      height: height,
      landingCenterY: landingCenterY,
      isMiss: !survive,
      vx: survive ? 0 : (x.sign == 0 ? 1 : x.sign) * 1.4,
      angVel: survive ? 0 : (x.sign == 0 ? 1 : x.sign) * 1.8,
    );
    _status = RoundStatus.dropping;
    AudioService.sfx(Sfx.drop);
    _pushHud();
  }

  void cashOut() {
    if (_status != RoundStatus.swinging || _floor < 1) return;
    final payout = potentialWin;
    _status = RoundStatus.cashedOut;
    _resultReady = false;
    _shake = 0.3;
    _spawnCoinBurst();
    AudioService.sfx(Sfx.win);
    AudioService.haptic();
    onCashout?.call(_floor, payout);
    _pushHud();
    _scheduleResult();
  }

  /// Reveal the win/bust panel after a beat so the big headline multiplier can
  /// land first.
  void _scheduleResult() {
    final captured = _status;
    Future<void>.delayed(const Duration(milliseconds: 850), () {
      if (_status == captured && !_resultReady) {
        _resultReady = true;
        _pushHud();
      }
    });
  }

  /// Return to the idle/betting state, clearing the tower for a new round.
  void reset() {
    _status = RoundStatus.idle;
    _resultReady = false;
    _floor = 0;
    _multiplier = 0;
    _floorMult = 0;
    _history.clear();
    _placed.clear();
    _particles.clear();
    _floats.clear();
    _falling = null;
    _activeSkin = skinPicker();
    _cameraY = GameConfig.baseTopY - GameConfig.cameraOffsetBelowCenter;
    _pushHud();
  }

  // --- per-frame update -----------------------------------------------------
  void tick(double dt) {
    // Clamp huge dt (e.g. after a stall) so nothing teleports.
    dt = dt.clamp(0.0, 1 / 30);
    _cloudPhase += dt * 0.04;
    if (_shake > 0) _shake = math.max(0, _shake - dt * 1.2);

    if (hasHangingBlock) {
      _phase += dt * (math.pi / _halfPeriod);
      if (_phase > math.pi * 2) _phase -= math.pi * 2;
    }

    if (_status == RoundStatus.dropping && _falling != null) {
      _updateFalling(dt);
    }

    _updateCamera(dt);
    _updateParticles(dt);
    _updateFloats(dt);

    // Decay landing wobble on the most-recent block.
    if (_placed.isNotEmpty) {
      final top = _placed.last;
      if (top.tilt.abs() > 0.0005) {
        top.tilt *= math.pow(0.0025, dt).toDouble();
      } else {
        top.tilt = 0;
      }
    }

    notifyListeners();
  }

  void _updateFalling(double dt) {
    final f = _falling!;
    f.vy += GameConfig.dropGravity * dt;
    f.y += f.vy * dt;
    f.x += f.vx * dt;
    f.angle += f.angVel * dt;

    if (!f.isMiss) {
      // Ease horizontally toward the tower centre while dropping so a surviving
      // block always seats itself perfectly aligned (no drift over many floors).
      f.x += (0 - f.x) * math.min(1.0, dt * 9);
      if (f.y >= f.landingCenterY) {
        _land(f);
      }
    } else {
      // Missed: let it tumble past the tower top, then bust once it's clearly
      // below the landing line.
      if (_status == RoundStatus.dropping &&
          f.y > f.landingCenterY + f.height * 0.9) {
        _bust();
      }
      // Remove once it has fallen off the bottom of the view.
      if (f.y > _cameraY + GameConfig.missFallDepth) {
        _falling = null;
      }
    }
  }

  void _land(FallingBlock f) {
    final placed = PlacedBlock(
      skin: f.skin,
      centerX: 0,
      topY: towerTopY - f.height,
      width: f.width,
      height: f.height,
      tilt: 0,
    );
    _placed.add(placed);
    _falling = null;
    _floor += 1;

    // Each floor rolls its own multiplier; the payout multiplier is the
    // running product of all of them.
    _floorMult = _spec.rollFloorMultiplier(_rand);
    _multiplier = _multiplier <= 0 ? _floorMult : _multiplier * _floorMult;
    _multiplier = (_multiplier * 100).round() / 100;
    _history.insert(0, _floorMult);
    _shake = 0.3;

    _spawnDust(placed);
    _spawnPerfectSpark(placed);

    AudioService.sfx(Sfx.place);
    Future<void>.delayed(const Duration(milliseconds: 60), () {
      AudioService.sfx(Sfx.success);
    });
    AudioService.haptic();

    onFloorPlaced?.call(_floor);

    // Next block.
    _activeSkin = skinPicker();
    _status = RoundStatus.swinging;
    _pushHud();
  }

  void _bust() {
    _status = RoundStatus.busted;
    _resultReady = false;
    _shake = 0.6;
    AudioService.sfx(Sfx.fail);
    AudioService.haptic(heavy: true);
    onBust?.call(_floor);
    _pushHud();
    _scheduleResult();
  }

  void _updateCamera(double dt) {
    final target = towerTopY - GameConfig.cameraOffsetBelowCenter;
    // Camera only climbs (smaller Y), never sinks back down.
    final desired = math.min(_cameraY, target);
    _cameraY += (desired - _cameraY) *
        (1 - math.exp(-dt * GameConfig.cameraLerp));
  }

  void _updateParticles(double dt) {
    for (final p in _particles) {
      p.vy += p.gravity * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.life -= dt;
    }
    _particles.removeWhere((p) => p.life <= 0);
  }

  void _updateFloats(double dt) {
    for (final f in _floats) {
      f.y -= dt * 1.3;
      f.life -= dt * 0.8;
    }
    _floats.removeWhere((f) => f.life <= 0);
  }

  // --- FX spawners ----------------------------------------------------------
  void _spawnDust(PlacedBlock b) {
    final y = b.topY + b.height; // bottom of the freshly placed block
    final hw = b.width / 2;
    // Big soft cloud puffs bursting sideways from the base of the block, like
    // the reference's impact smoke.
    for (var i = 0; i < 24; i++) {
      final side = i.isEven ? -1 : 1;
      final spread = _rand.nextDouble();
      _particles.add(Particle(
        x: b.centerX + side * hw * (0.25 + spread * 0.9),
        y: y - 0.1 - _rand.nextDouble() * 0.35,
        vx: side * (1.4 + _rand.nextDouble() * 3.4),
        vy: -0.3 - _rand.nextDouble() * 1.1,
        life: 0.55 + _rand.nextDouble() * 0.5,
        size: 0.32 + _rand.nextDouble() * 0.5,
        color: const Color(0xFFF3EEE3),
        gravity: 2.6,
        soft: true,
      ));
    }
  }

  void _spawnPerfectSpark(PlacedBlock b) {
    for (var i = 0; i < 16; i++) {
      final a = (i / 16) * math.pi * 2;
      _particles.add(Particle(
        x: b.centerX,
        y: b.topY,
        vx: math.cos(a) * (2.2 + _rand.nextDouble()),
        vy: math.sin(a) * (2.2 + _rand.nextDouble()),
        life: 0.4 + _rand.nextDouble() * 0.3,
        size: 0.1 + _rand.nextDouble() * 0.12,
        color: AppColors.gold,
        gravity: 1.5,
      ));
    }
  }

  void _spawnCoinBurst() {
    final topY = towerTopY;
    for (var i = 0; i < 24; i++) {
      final a = -math.pi / 2 + (_rand.nextDouble() - 0.5) * 1.6;
      final speed = 3.0 + _rand.nextDouble() * 4.0;
      _particles.add(Particle(
        x: (_rand.nextDouble() - 0.5) * 2,
        y: topY,
        vx: math.cos(a) * speed,
        vy: math.sin(a) * speed,
        life: 0.7 + _rand.nextDouble() * 0.5,
        size: 0.16 + _rand.nextDouble() * 0.12,
        color: AppColors.gold,
        gravity: 9.0,
      ));
    }
  }

  void _pushHud() {
    hud.value = HudData(
      status: _status,
      floor: _floor,
      multiplier: _multiplier,
      lastFloorMult: _floorMult,
      potentialWin: potentialWin,
      bet: _bet,
      canCashout: _status == RoundStatus.swinging && _floor >= 1,
      history: List.unmodifiable(_history),
      lastWasPerfect: false,
      resultReady: _resultReady,
    );
  }

  @override
  void dispose() {
    hud.dispose();
    super.dispose();
  }
}
