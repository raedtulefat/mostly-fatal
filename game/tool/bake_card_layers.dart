// Run with flutter test tool/bake_card_layers.dart from the game directory.
// Keep the generated dungeon in backgrounds/primary.png. Only its lower
// void is cleared. The archived cards supply the original panel and trim art.
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

const _card = Rect.fromLTWH(0, 0, 1024, 1536);
const _backgrounds = 'assets/cards/backgrounds';
const _frames = 'assets/cards/frames';

Future<Image> _read(String path) async {
  final codec = await instantiateImageCodec(File(path).readAsBytesSync());
  try {
    final image = (await codec.getNextFrame()).image;
    addTearDown(image.dispose);
    expect((image.width, image.height), (1024, 1536), reason: path);
    return image;
  } finally {
    codec.dispose();
  }
}

Future<void> _export(String path, void Function(Canvas) draw) async {
  final recorder = PictureRecorder();
  draw(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(1024, 1536);
  try {
    final bytes = await image.toByteData(format: ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  } finally {
    image.dispose();
    picture.dispose();
  }
}

// Trace the two silhouettes in the original paintings. Extend the panel
// to the outer edges so a border can be removed or swapped independently.
final _slab = Path()
  ..moveTo(23, 1126)
  ..lineTo(61, 1109)
  ..lineTo(140, 1116)
  ..lineTo(161, 1126)
  ..lineTo(224, 1130)
  ..lineTo(260, 1124)
  ..lineTo(305, 1128)
  ..lineTo(397, 1124)
  ..lineTo(465, 1117)
  ..lineTo(565, 1130)
  ..lineTo(643, 1127)
  ..lineTo(669, 1117)
  ..lineTo(765, 1129)
  ..lineTo(839, 1122)
  ..lineTo(867, 1127)
  ..lineTo(900, 1123)
  ..lineTo(929, 1124)
  ..lineTo(945, 1110)
  ..lineTo(1000, 1108)
  ..lineTo(1000, 1514)
  ..lineTo(23, 1514)
  ..close();

final _chest = Path()
  ..moveTo(23, 1310)
  ..lineTo(73, 1138)
  ..lineTo(35, 1052)
  ..lineTo(47, 1019)
  ..lineTo(62, 1014)
  ..lineTo(110, 1013)
  ..lineTo(113, 1019)
  ..lineTo(909, 1019)
  ..lineTo(912, 1013)
  ..lineTo(960, 1014)
  ..lineTo(976, 1019)
  ..lineTo(988, 1052)
  ..lineTo(950, 1138)
  ..lineTo(1000, 1310)
  ..lineTo(1000, 1514)
  ..lineTo(23, 1514)
  ..close();

void _panel(
  Canvas canvas,
  Image source,
  Path outline,
  double top, {
  double overlap = 0,
}) {
  canvas.save();
  canvas.translate(0, top - overlap);
  canvas.scale(1024 / 977, (1536 - top + overlap) / (1514 - top));
  canvas.translate(-23, -top);
  canvas.clipPath(outline);
  canvas.drawImage(
    source,
    Offset.zero,
    Paint()..filterQuality = FilterQuality.low,
  );
  canvas.restore();
}

// The bronze trim has a narrower bevel and a slightly shallower swallowtail.
Path _trim({bool bronze = false}) {
  final path = Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(_card)
    ..addRect(
      bronze
          ? const Rect.fromLTRB(22, 20, 1000, 1515)
          : const Rect.fromLTRB(22, 21, 1002, 1515),
    );
  for (final x in [120.0, 903.0]) {
    final top = bronze ? 36.5 : 39.5;
    final half = bronze ? 67.5 : 67.0;
    path
      ..moveTo(x - 84, top)
      ..lineTo(x + 84, top)
      ..lineTo(x + 75, 48)
      ..lineTo(x + half, 48)
      ..lineTo(x + half, 269)
      ..lineTo(x, 211)
      ..lineTo(x - half, 269)
      ..lineTo(x - half, 48)
      ..lineTo(x - 75, 48)
      ..close();
  }
  return path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Export four unframed scenes and the three transparent frame sets',
    () async {
      final primary = await _read('$_backgrounds/primary.png');
      final monster = await _read(
        '../style/references/enemy-dungeon-original.png',
      );
      final weapon = await _read(
        '../style/references/weapon-open-chest-ruins.png',
      );
      void dungeon(Canvas canvas) {
        canvas.drawImage(primary, Offset.zero, Paint());
        canvas.drawRect(
          const Rect.fromLTRB(0, 1128, 1024, 1536),
          Paint()..color = const Color(0xff000000),
        );
      }

      await _export('$_backgrounds/primary.png', dungeon);
      await _export('$_backgrounds/enemy-default.png', (canvas) {
        dungeon(canvas);
        // Overlap the lip with the paving even at its deepest chips.
        _panel(canvas, monster, _slab, 1108, overlap: 4);
      });
      await _export('$_backgrounds/health-default.png', (canvas) {
        dungeon(canvas);
        // The recess behind the hinges darkens on both sides of the chest.
        canvas.drawRect(
          const Rect.fromLTRB(0, 1013, 1024, 1128),
          Paint()
            ..shader = Gradient.linear(
              const Offset(0, 1013),
              const Offset(0, 1128),
              const [Color(0x00000000), Color(0xff000000)],
            ),
        );
        _panel(canvas, weapon, _chest, 1013);
      });
      File('$_backgrounds/health-default.png')
          .copySync('$_backgrounds/weapons-default.png');

      Directory(_frames).createSync(recursive: true);
      await _export('$_frames/monster.png', (canvas) {
        canvas.clipPath(_trim());
        canvas.drawImage(monster, Offset.zero, Paint());
      });
      await _export('$_frames/health.png', (canvas) {
        canvas.drawPath(_trim(), Paint()..color = const Color(0xffb32626));
      });
      await _export('$_frames/weapon.png', (canvas) {
        canvas.clipPath(_trim(bronze: true));
        canvas.drawImage(weapon, Offset.zero, Paint());
      });
    },
  );
}
