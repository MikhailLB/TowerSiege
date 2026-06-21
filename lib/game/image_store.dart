import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;

import '../app/app_assets.dart';
import 'game_config.dart';

/// Decodes and caches every gameplay [ui.Image] once, up-front, so the painter
/// can draw synchronously every frame. Also pre-computes the clamped aspect
/// ratio used to size each block skin.
class ImageStore {
  ImageStore._();

  static final ImageStore instance = ImageStore._();

  final Map<String, ui.Image> _images = {};
  final Map<int, double> _blockAspect = {}; // skin -> height/width (clamped)
  bool _loaded = false;

  bool get isLoaded => _loaded;

  ui.Image? operator [](String path) => _images[path];

  ui.Image get sky => _images[AppAssets.sky]!;
  ui.Image get city => _images[AppAssets.cityBackdrop]!;
  ui.Image get base => _images[AppAssets.startBlock]!;
  ui.Image get hook => _images[AppAssets.hook]!;
  ui.Image get cloud1 => _images[AppAssets.cloud1]!;
  ui.Image get cloud2 => _images[AppAssets.cloud2]!;
  ui.Image block(int skin) => _images[AppAssets.block(skin)]!;

  /// Block render height in world units for [skin].
  double blockHeight(int skin) =>
      GameConfig.blockWidth * (_blockAspect[skin] ?? 1.0);

  Future<void> load() async {
    if (_loaded) return;
    final paths = <String>[
      AppAssets.sky,
      AppAssets.cityBackdrop,
      AppAssets.startBlock,
      AppAssets.hook,
      AppAssets.cloud1,
      AppAssets.cloud2,
      ...AppAssets.allBlocks,
    ];
    for (final p in paths) {
      _images[p] = await _decode(p);
    }
    for (var skin = 1; skin <= AppAssets.blockCount; skin++) {
      final img = _images[AppAssets.block(skin)]!;
      final raw = img.height / img.width;
      _blockAspect[skin] = raw.clamp(
        GameConfig.minBlockAspect,
        GameConfig.maxBlockAspect,
      );
    }
    _loaded = true;
  }

  static Future<ui.Image> _decode(String assetPath) async {
    final data = await rootBundle.load(assetPath);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    return frame.image;
  }
}
