import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

const _stoneDiameter = 38.0;

/// Decode one small copy for the whole app, including every builder slider.
Future<ui.Image?> loadSliderStone() async {
  try {
    final bytes = await rootBundle.load('assets/menu/slider-stone.png');
    final codec = await ui.instantiateImageCodec(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      targetWidth: 168,
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  } catch (error) {
    debugPrint('Could not load the slider stone: $error');
    return null;
  }
}

SliderThemeData stoneSliderTheme(ui.Image? image) => SliderThemeData(
  trackHeight: 6,
  trackShape: const RoundedRectSliderTrackShape(),
  activeTrackColor: const Color(0xff8d8378),
  inactiveTrackColor: Colors.white,
  tickMarkShape: SliderTickMarkShape.noTickMark,
  thumbShape: image == null
      ? const RoundSliderThumbShape(enabledThumbRadius: _stoneDiameter / 2)
      : _StoneThumb(image),
  thumbColor: const Color(0xffad9581),
  overlayColor: const Color(0x30e9e3d6),
);

class _StoneThumb extends SliderComponentShape {
  const _StoneThumb(this.image);

  final ui.Image image;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.square(_stoneDiameter);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    // Allow two pixels of transparent padding around the chipped rim.
    paintImage(
      canvas: context.canvas,
      rect: Rect.fromCircle(center: center, radius: _stoneDiameter / 2 + 2),
      image: image,
      filterQuality: FilterQuality.medium,
    );
  }
}
