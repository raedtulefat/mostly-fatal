import 'dart:ui';

import 'package:flutter/services.dart' show rootBundle;

/// Both the offline renderer and the game use this layout. A seed selects a
/// pair of neighbouring cells, so pressing a button keeps the same carving.
enum SlabTile {
  sandstone(0, 384, 48, 6),
  disabled(384, 384, 48, 4, paired: false),
  danger(512, 384, 48, 2),
  compact(640, 64, 48, 5),
  obsidian(704, 384, 288, 2, paired: false);

  const SlabTile(
    this.top,
    this.width,
    this.height,
    this.variants, {
    this.paired = true,
  });

  final int top, width, height, variants;
  final bool paired;
  static const asset = 'assets/menu/slabs.png';
  static const sheetWidth = 800, sheetHeight = 1008, scale = 2, pad = 8;

  Rect cell(int variant, bool pressed) {
    final index = paired ? 2 * variant + (pressed ? 1 : 0) : variant;
    final cols = sheetWidth ~/ (width + 2 * pad);
    return Rect.fromLTWH(
      (index % cols * (width + 2 * pad) + pad).toDouble(),
      (top + index ~/ cols * (height + 2 * pad) + pad).toDouble(),
      width.toDouble(),
      height.toDouble(),
    );
  }

  static Future<Image> load() async {
    final bytes = await rootBundle.load(asset);
    final codec = await instantiateImageCodec(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  static final _paint = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.low;

  /// Scale the middle of the slab and keep the corners and bevels intact.
  void draw(Canvas canvas, Image sheet, int seed, bool pressed, Size size) {
    final src = cell(seed % variants, pressed);
    final dst = Offset.zero & size;
    void piece(Rect from, Rect to) {
      canvas.drawImageRect(
        sheet,
        Rect.fromLTRB(
          from.left * scale,
          from.top * scale,
          from.right * scale,
          from.bottom * scale,
        ),
        to,
        _paint,
      );
    }

    if (this == compact || size == src.size) {
      piece(src.inflate(pad.toDouble()), dst.inflate(pad.toDouble()));
      return;
    }
    final x = size.width < 36 ? size.width / 3 : 16.0;
    final y = size.height < 44 ? size.height / 3 : 20.0;
    void strip(double top, double bottom, double toTop, double toBottom) {
      piece(
        Rect.fromLTRB(src.left - pad, top, src.left + x, bottom),
        Rect.fromLTRB(-pad.toDouble(), toTop, x, toBottom),
      );
      piece(
        Rect.fromLTRB(src.left + x, top, src.right - x, bottom),
        Rect.fromLTRB(x, toTop, size.width - x, toBottom),
      );
      piece(
        Rect.fromLTRB(src.right - x, top, src.right + pad, bottom),
        Rect.fromLTRB(size.width - x, toTop, size.width + pad, toBottom),
      );
    }

    if (size.height == src.height) {
      strip(
        src.top - pad,
        src.bottom + pad,
        -pad.toDouble(),
        size.height + pad,
      );
    } else {
      strip(src.top - pad, src.top + y, -pad.toDouble(), y);
      strip(src.top + y, src.bottom - y, y, size.height - y);
      strip(
        src.bottom - y,
        src.bottom + pad,
        size.height - y,
        size.height + pad,
      );
    }
  }
}
