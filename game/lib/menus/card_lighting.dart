import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:mostly_fatal/game/dungeon/deck.dart';

// The order matches the material selector in card_light.frag.
enum _Layer { silverAsh, bronze, consumable, weapon }

// Where the original silhouette meets the paving, in 1024 × 1536 source
// pixels. These travel through the same framing transform as the illustration.
typedef _Foot = ({double x, double y, double radius});

const _feet = <String, _Foot>{
  'apple.png': (x: 476, y: 1347, radius: 224),
  'cheese.png': (x: 391, y: 1332, radius: 337),
  'bread.png': (x: 448, y: 1327, radius: 290),
  'healing_herbs.png': (x: 222, y: 1398, radius: 123),
  'roasted_drumstick.png': (x: 345, y: 1354, radius: 158),
  'health_potion.png': (x: 504, y: 1398, radius: 245),
  'elixir_of_life.png': (x: 500, y: 1420, radius: 244),
  'ambrosia.png': (x: 495, y: 1344, radius: 174),
  'dragon_heart.png': (x: 450, y: 1394, radius: 101),
  'dagger.png': (x: 258, y: 1453, radius: 63),
  'short-sword.png': (x: 237, y: 1493, radius: 65),
  'war-axe.png': (x: 278, y: 1494, radius: 72),
  'morning-star.png': (x: 184, y: 1449, radius: 56),
  'longsword.png': (x: 166, y: 1510, radius: 42),
  'warhammer.png': (x: 251, y: 1489, radius: 65),
  'battle-axe.png': (x: 228, y: 1470, radius: 54),
  'greatsword.png': (x: 177, y: 1488, radius: 43),
  'dragon-slayer.png': (x: 185, y: 1467, radius: 50),
};

// Use the same decoded frame as Image.asset, including its thumbnail cache.
// Keep the stock image if a platform supplies a non-texture image or needs
// its own accessibility inversion.
ImageFrameBuilder? cardLighting(String asset, {required bool onFloor}) {
  final layer = switch (asset) {
    healthBackground => _Layer.silverAsh,
    weaponsBackground => _Layer.bronze,
    _ when isHealthAsset(asset) => _Layer.consumable,
    _ when isWeaponAsset(asset) => _Layer.weapon,
    _ => null,
  };
  if (layer == null) return null;
  final foot = onFloor ? _feet[asset.split('/').last] : null;
  return (context, child, frame, synchronous) {
    if (child is! RawImage || child.invertColors) {
      return child;
    }
    return _LitArt(child, layer, foot);
  };
}

class _LitArt extends StatefulWidget {
  const _LitArt(this.frame, this.layer, this.foot);
  final RawImage frame;
  final _Layer layer;
  final _Foot? foot;

  @override
  State<_LitArt> createState() => _LitArtState();
}

class _LitArtState extends State<_LitArt> {
  static ui.FragmentProgram? _program;
  static final _loading = _load();
  ui.Image? _lit;

  static Future<void> _load() async {
    try {
      _program = await ui.FragmentProgram.fromAsset('shaders/card_light.frag');
    } catch (error) {
      debugPrint('Using original card art without lighting: $error');
    }
  }

  @override
  void initState() {
    super.initState();
    if (_program != null) {
      _render();
    } else {
      _loading.then((_) {
        if (mounted && _program != null) setState(_render);
      });
    }
  }

  @override
  void didUpdateWidget(_LitArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_program != null &&
        (oldWidget.frame.image != widget.frame.image ||
            oldWidget.layer != widget.layer ||
            oldWidget.foot != widget.foot)) {
      _render();
    }
  }

  // Load the program alongside the art. Light a frame only once, before
  // Flutter scales it down, so narrow bevels stay smooth at phone sizes.
  void _render() {
    _lit?.dispose();
    _lit = null;
    final image = widget.frame.image;
    if (image == null) return;
    final foot = widget.foot;
    final shader = _program!.fragmentShader()
      ..setFloat(0, widget.layer.index.toDouble())
      ..setFloat(1, foot?.x ?? 0)
      ..setFloat(2, foot?.y ?? 0)
      ..setFloat(3, foot?.radius ?? 0)
      ..setImageSampler(0, image, filterQuality: FilterQuality.low);
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..scale(image.width / 1024, image.height / 1536)
      ..drawRect(
        const Rect.fromLTWH(0, 0, 1024, 1536),
        Paint()..shader = shader,
      );
    final picture = recorder.endRecording();
    try {
      _lit = picture.toImageSync(image.width, image.height);
    } finally {
      picture.dispose();
      shader.dispose();
    }
  }

  @override
  void dispose() {
    _lit?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final frame = widget.frame;
    if (_lit == null) return frame;
    return RawImage(
      image: _lit,
      fit: frame.fit,
      alignment: frame.alignment,
      filterQuality: frame.filterQuality,
    );
  }
}
