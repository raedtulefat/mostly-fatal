// Regenerate from the real painter with flutter test tool/bake_slabs.dart.
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mostly_fatal/ui/slab_sheet.dart';
import 'package:mostly_fatal/ui/stone.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Bake the seeded menu slabs', () async {
    stone.setDynamicSlabs(true);
    final program = await FragmentProgram.fromAsset('shaders/stone.frag');
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder)..scale(SlabTile.scale.toDouble());
    final shaders = <FragmentShader>[];
    for (final tile in SlabTile.values) {
      for (var i = 0; i < tile.variants; i++) {
        final seed = 734972 + tile.index * 1009 + i * 7919;
        for (final pressed in [false, if (tile.paired) true]) {
          final cell = tile.cell(i, pressed);
          final shader = tile == SlabTile.obsidian
              ? null
              : program.fragmentShader();
          if (shader != null) shaders.add(shader);
          final painter = tile == SlabTile.obsidian
              ? StonePainter.modal(seed)
              : StonePainter(
                  seed,
                  tile != SlabTile.disabled,
                  tile == SlabTile.danger,
                  pressed,
                  shader,
                );
          canvas.save();
          canvas.clipRect(cell.inflate(SlabTile.pad.toDouble()));
          canvas.translate(cell.left, cell.top);
          painter.paint(canvas, cell.size);
          canvas.restore();
        }
      }
    }
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      SlabTile.sheetWidth * SlabTile.scale,
      SlabTile.sheetHeight * SlabTile.scale,
    );
    try {
      final data = await image.toByteData(format: ImageByteFormat.png);
      File(SlabTile.asset).writeAsBytesSync(data!.buffer.asUint8List());
    } finally {
      image.dispose();
      picture.dispose();
      for (final shader in shaders) {
        shader.dispose();
      }
    }
  });
}
