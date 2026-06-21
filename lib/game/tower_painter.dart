import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'game_config.dart';
import 'image_store.dart';
import 'tower_engine.dart';

/// Renders the whole playfield each frame from [TowerEngine] state. Works in
/// world units (Y down, tower grows up) mapped onto the canvas with a vertical
/// camera. Repaints are driven by the engine's [ChangeNotifier].
class TowerPainter extends CustomPainter {
  TowerPainter({
    required this.engine,
    required this.skyTop,
    required this.skyBottom,
  }) : super(repaint: engine);

  final TowerEngine engine;
  final Color skyTop;
  final Color skyBottom;

  final ImageStore images = ImageStore.instance;
  final math.Random _rng = math.Random();

  late double _scale;
  late double _camY;
  late double _centerY;
  late Size _size;
  Offset _shakeOff = Offset.zero;

  Offset _w2s(double wx, double wy) => Offset(
        _size.width / 2 + wx * _scale + _shakeOff.dx,
        _centerY + (wy - _camY) * _scale + _shakeOff.dy,
      );

  @override
  void paint(Canvas canvas, Size size) {
    if (!images.isLoaded) return;
    _size = size;
    _scale = size.width / GameConfig.worldWidth;
    _camY = engine.cameraY;
    _centerY = size.height * 0.5;
    final shake = engine.shake;
    _shakeOff = shake > 0
        ? Offset((_rng.nextDouble() - 0.5), (_rng.nextDouble() - 0.5)) *
            shake *
            _scale *
            0.5
        : Offset.zero;

    _paintSky(canvas, size);
    _paintClouds(canvas, size);
    _paintCity(canvas);
    _paintGround(canvas);
    _paintBase(canvas);
    _paintPlaced(canvas);
    _paintFalling(canvas);
    _paintCrane(canvas);
    _paintParticles(canvas);
    _paintFloats(canvas);
  }

  void _paintSky(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(size.width / 2, 0),
          Offset(size.width / 2, size.height),
          [skyTop, skyBottom],
        ),
    );
  }

  void _paintClouds(Canvas canvas, Size size) {
    final paint = Paint()
      ..filterQuality = FilterQuality.low
      ..color = Colors.white.withValues(alpha: 0.92);
    final imgs = [images.cloud1, images.cloud2, images.cloud1];
    // Gentle downward drift as the camera climbs (clouds appear to fall away).
    final paraY = -_camY * _scale * 0.1;
    for (var i = 0; i < 3; i++) {
      final img = imgs[i];
      final cw = size.width * (0.42 + i * 0.08);
      final ch = cw * img.height / img.width;
      final speed = 0.5 + i * 0.25;
      final span = size.width + cw + 80;
      final x =
          (engine.cloudPhase * speed * size.width + i * span * 0.41) % span - cw;
      final y = size.height * (0.1 + i * 0.18) + paraY * (0.4 + i * 0.2);
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        Rect.fromLTWH(x, y, cw, ch),
        paint,
      );
    }
  }

  void _paintCity(Canvas canvas) {
    final img = images.city;
    final aspect = img.height / img.width;
    // City strip spans the full world width and sits with its base on the
    // ground line, drawn slightly wider so the edges bleed past the screen.
    const wWidth = GameConfig.worldWidth * 1.06;
    final wHeight = wWidth * aspect;
    const bottom = GameConfig.groundY;
    final top = bottom - wHeight;
    final tl = _w2s(-wWidth / 2, top);
    final br = _w2s(wWidth / 2, bottom);
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Rect.fromLTRB(tl.dx, tl.dy, br.dx, br.dy),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  void _paintGround(Canvas canvas) {
    final topLeft = _w2s(-GameConfig.worldWidth, GameConfig.groundY);
    final bottom = topLeft.dy + _size.height * 2;
    final rect = Rect.fromLTRB(0, topLeft.dy, _size.width, bottom);
    if (rect.bottom < 0 || rect.top > _size.height) return;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, rect.top),
          Offset(0, rect.top + _size.height * 0.5),
          [const Color(0xFF5A4632), const Color(0xFF2E2114)],
        ),
    );
    // Cobble seam highlight at the very top of the ground.
    canvas.drawRect(
      Rect.fromLTWH(0, topLeft.dy, _size.width, 3),
      Paint()..color = const Color(0xFF6E573E),
    );
  }

  void _paintBase(Canvas canvas) {
    final img = images.base;
    final top = GameConfig.baseTopY;
    final tl = _w2s(-GameConfig.baseWidth / 2, top);
    final br = _w2s(GameConfig.baseWidth / 2, GameConfig.groundY);
    // Soft glow behind the base (the painted sunburst vibe).
    final c = _w2s(0, top + GameConfig.baseHeight * 0.4);
    canvas.drawCircle(
      c,
      GameConfig.baseWidth * _scale * 0.62,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          GameConfig.baseWidth * _scale * 0.62,
          [const Color(0x66FFE9A8), const Color(0x00FFE9A8)],
        ),
    );
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Rect.fromLTRB(tl.dx, tl.dy, br.dx, br.dy),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  void _paintPlaced(Canvas canvas) {
    for (final b in engine.placed) {
      _drawBlockSprite(
        canvas,
        b.skin,
        b.centerX,
        b.centerY,
        b.width,
        b.height,
        b.tilt,
      );
    }
  }

  void _paintFalling(Canvas canvas) {
    final f = engine.falling;
    if (f == null) return;
    _drawBlockSprite(canvas, f.skin, f.x, f.y, f.width, f.height, f.angle);
  }

  void _paintCrane(Canvas canvas) {
    final hookImg = images.hook;
    final cx = engine.craneX;
    final hookCenterY = _camY - GameConfig.hookAnchorAboveCamera;
    final hookAspect = hookImg.width / hookImg.height;
    const hookHWorld = GameConfig.hookHeight;
    final hookWWorld = hookHWorld * hookAspect;
    final hookCenter = _w2s(cx, hookCenterY);
    final hookBottomWorldY = hookCenterY + hookHWorld / 2;

    // Hanging block + chains.
    if (engine.hasHangingBlock) {
      final blockCY = engine.hangingCenterY;
      final blockTopY = blockCY - engine.activeHeight / 2;
      final chainPaint = Paint()
        ..color = const Color(0xFF20242B)
        ..strokeWidth = math.max(2, 0.07 * _scale)
        ..strokeCap = StrokeCap.round;
      final hookBottom = _w2s(cx, hookBottomWorldY);
      const inset = GameConfig.blockWidth * 0.12;
      final lAttach = _w2s(cx - GameConfig.blockWidth / 2 + inset, blockTopY);
      final rAttach = _w2s(cx + GameConfig.blockWidth / 2 - inset, blockTopY);
      canvas.drawLine(hookBottom, lAttach, chainPaint);
      canvas.drawLine(hookBottom, rAttach, chainPaint);
      _drawBlockSprite(
        canvas,
        engine.activeSkin,
        cx,
        blockCY,
        GameConfig.blockWidth,
        engine.activeHeight,
        0,
      );
    }

    // Hook sprite on top (its cables in the art extend up off-screen).
    final hookW = hookWWorld * _scale;
    final hookH = hookHWorld * _scale;
    canvas.drawImageRect(
      hookImg,
      Rect.fromLTWH(0, 0, hookImg.width.toDouble(), hookImg.height.toDouble()),
      Rect.fromCenter(
          center: hookCenter, width: hookW, height: hookH),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  void _paintParticles(Canvas canvas) {
    for (final p in engine.particles) {
      final t = (p.life / p.maxLife).clamp(0.0, 1.0);
      final center = _w2s(p.x, p.y);
      final r = p.size * _scale * (p.shrink ? t : 1.0);
      if (r <= 0) continue;
      final paint = Paint()
        ..color = p.color.withValues(alpha: (p.soft ? t * 0.85 : t).clamp(0.0, 1.0));
      if (p.soft) {
        paint.maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.5);
      }
      canvas.drawCircle(center, r, paint);
    }
  }

  void _paintFloats(Canvas canvas) {
    for (final f in engine.floats) {
      final t = f.life.clamp(0.0, 1.0);
      final center = _w2s(f.x, f.y);
      final tp = TextPainter(
        text: TextSpan(
          text: f.text,
          style: TextStyle(
            fontSize: math.max(13, 0.62 * _scale),
            fontWeight: FontWeight.w800,
            color: f.color.withValues(alpha: t),
            shadows: const [
              Shadow(blurRadius: 5, color: Colors.black54, offset: Offset(1, 1)),
            ],
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
    }
  }

  void _drawBlockSprite(
    Canvas canvas,
    int skin,
    double cx,
    double cy,
    double wWorld,
    double hWorld,
    double angle,
  ) {
    final img = images.block(skin);
    final center = _w2s(cx, cy);
    final w = wWorld * _scale;
    final h = hWorld * _scale;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (angle != 0) canvas.rotate(angle);
    // Subtle contact shadow under each block for depth.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(0, h * 0.42), width: w * 0.92, height: h * 0.18),
        Radius.circular(h * 0.09),
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Rect.fromCenter(center: Offset.zero, width: w, height: h),
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant TowerPainter oldDelegate) =>
      oldDelegate.skyTop != skyTop || oldDelegate.skyBottom != skyBottom;
}
