import 'dart:ui';

import 'package:flutter/services.dart' show rootBundle;

/// One small, shared texture for the whole disc. Drawing the resting face
/// uploads the reverse, wall and shadows before the first throw.
abstract final class FleeSheet {
  static const asset = 'assets/table/flee_chip_sheet.webp';
  static const width = 1024, height = 768;
  static const front = Rect.fromLTWH(4, 4, 504, 504);
  static const back = Rect.fromLTWH(516, 4, 504, 504);
  static const cap = Rect.fromLTWH(8, 520, 240, 240);
  static const wall = Rect.fromLTWH(264, 520, 240, 80);
  static const contact = Rect.fromLTWH(520, 520, 240, 240);
  static const diffuse = Rect.fromLTWH(776, 520, 240, 240);
  static const faceFill = .90;
  static const contactSpan = 1.42, diffuseSpan = 2.5;

  static Image? _image;
  static Image? get image => _image;
  static Future<void>? _loading;

  static Future<void> load() => _loading ??= _decode();

  static Future<void> _decode() async {
    try {
      final bytes = await rootBundle.load(asset);
      final codec = await instantiateImageCodec(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      );
      try {
        _image = (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
    } catch (_) {
      _loading = null;
      rethrow;
    }
  }
}
