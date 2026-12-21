// Run with flutter test tool/bake_card_layers.dart from the game directory.
// The card back export also needs cwebp on PATH.
// Primary supplies every dungeon. Only pass --dart-define=PRIMARY_BEAM_PERCENT=20
// to reset its lighting from the two original paintings.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/rendering.dart' show Matrix4;
import 'package:flutter_test/flutter_test.dart';
import 'package:mostly_fatal/game/dungeon/deck.dart' show cardCornerFraction;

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

final _radius = _card.width * cardCornerFraction;
final _outline = RRect.fromRectAndRadius(_card, Radius.circular(_radius));

// Wrap the original bevel or gold lines round each corner. For each ray
// from the centre of the arc, map the square edge onto the circular one.
// The straight runs and the art inside the print stay at their original size.
void _print(Canvas canvas, Image source) {
  canvas.save();
  final shader = ImageShader(
    source,
    TileMode.clamp,
    TileMode.clamp,
    Matrix4.identity().storage,
    filterQuality: FilterQuality.low,
  );
  final paint = Paint()..shader = shader;
  const steps = 32;
  for (final sx in [-1.0, 1.0]) {
    for (final sy in [-1.0, 1.0]) {
      final centre = Offset(
        sx < 0 ? _radius : _card.width - _radius,
        sy < 0 ? _radius : _card.height - _radius,
      );
      final points = [centre], texture = [centre];
      for (var i = 0; i <= steps; i++) {
        final angle = math.pi * i / (2 * steps);
        final ray = Offset(sx * math.cos(angle), sy * math.sin(angle));
        points.add(centre + ray * _radius);
        texture.add(
          centre + ray * (_radius / math.max(ray.dx.abs(), ray.dy.abs())),
        );
      }
      final corner = Vertices(
        VertexMode.triangleFan,
        points,
        textureCoordinates: texture,
      );
      canvas.drawVertices(corner, BlendMode.src, paint);
      corner.dispose();
      // Keep the old square mitre out of the antialiased outer edge.
      canvas.clipRect(
        Rect.fromPoints(centre, centre + Offset(sx, sy) * _radius),
        clipOp: ClipOp.difference,
        doAntiAlias: false,
      );
    }
  }
  shader.dispose();
  canvas.drawImage(source, Offset.zero, Paint());
  canvas.restore();
}

void _frame(Canvas canvas, {Image? source, bool bronze = false}) {
  final crimson = Paint()..color = const Color(0xffb32626);
  final rim = Path()
    ..fillType = PathFillType.evenOdd
    ..addRRect(_outline)
    ..addRRect(_outline.deflate(21));
  if (source == null) {
    canvas.drawPath(rim, crimson);
  } else {
    canvas.save();
    canvas.clipPath(rim);
    _print(canvas, source);
    canvas.restore();
  }

  // Extend only the heads of the flags. The tabs overlap the rim to avoid
  // a hairline at small scales. Keep both swallowtails and symbols in place.
  const top = 17.0;
  final oldTop = bronze ? 36.5 : 39.5;
  final half = bronze ? 67.5 : 67.0;
  final shoulder = top + (48 - oldTop) * (211 - top) / (211 - oldTop);
  final flags = Path();
  for (final x in [120.0, 903.0]) {
    flags
      ..moveTo(x - 84, top)
      ..lineTo(x + 84, top)
      ..lineTo(x + 75, shoulder)
      ..lineTo(x + half, shoulder)
      ..lineTo(x + half, 269)
      ..lineTo(x, 211)
      ..lineTo(x - half, 269)
      ..lineTo(x - half, shoulder)
      ..lineTo(x - 75, shoulder)
      ..close();
  }
  if (source == null) {
    canvas.drawPath(flags, crimson);
  } else {
    canvas.save();
    canvas.clipPath(flags);
    canvas.drawImageRect(
      source,
      Rect.fromLTRB(0, oldTop, 1024, 211),
      const Rect.fromLTRB(0, top, 1024, 211),
      Paint()..filterQuality = FilterQuality.low,
    );
    const tails = Rect.fromLTRB(0, 211, 1024, 269);
    canvas.drawImageRect(source, tails, tails, Paint());
    canvas.restore();
  }
}

// Keep the published Primary as the source for ordinary exports. When
// retuning the shaft, always mix from the originals so it cannot fade twice.
Future<Image> _primary() async {
  const path = '$_backgrounds/primary.png';
  const setting = String.fromEnvironment('PRIMARY_BEAM_PERCENT');
  final relight = setting.isNotEmpty;
  final lit = await _read(
    relight ? '../cards/reference/primary-full-beam.png' : path,
  );
  final unlit = relight
      ? await _read('../cards/reference/primary-no-beam.png')
      : null;
  await _export(path, (canvas) {
    canvas.drawImage(lit, Offset.zero, Paint());
    if (unlit != null) {
      final percent = RangeError.checkValueInInterval(
        int.parse(setting),
        0,
        100,
      );
      final opacity = Color.fromRGBO(255, 255, 255, 1 - percent / 100);
      // Follow the diagonal beam. Feather outside the glow and stop well
      // before the paving, leaving the original floor and far wall intact.
      const area = Rect.fromLTWH(0, 0, 680, 660);
      canvas.saveLayer(area, Paint());
      canvas.drawImage(unlit, Offset.zero, Paint());
      canvas.translate(270, 245);
      canvas.rotate(math.pi / 4);
      canvas.scale(1, .58);
      canvas.drawPaint(
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = Gradient.radial(
            Offset.zero,
            460,
            [opacity, opacity, const Color(0x00ffffff)],
            const [0, .67, 1],
          ),
      );
      canvas.restore();
    }
    canvas.drawRect(
      const Rect.fromLTRB(0, 1128, 1024, 1536),
      Paint()..color = const Color(0xff000000),
    );
  });
  return _read(path);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Export four unframed scenes and the three transparent frame sets',
    () async {
      final primary = await _primary();
      final monster = await _read(
        '../style/references/enemy-dungeon-original.png',
      );
      final weapon = await _read(
        '../style/references/weapon-open-chest-ruins.png',
      );
      void dungeon(Canvas canvas) {
        canvas.drawImage(primary, Offset.zero, Paint());
      }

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
      await _export(
        '$_frames/monster.png',
        (canvas) => _frame(canvas, source: monster),
      );
      await _export('$_frames/health.png', _frame);
      await _export(
        '$_frames/weapon.png',
        (canvas) => _frame(canvas, source: weapon, bronze: true),
      );
    },
  );

  test('Export the rounded double border from the full-size print', () async {
    final back = await _read('../cards/reference/two-of-a-kind.png');
    final temp = Directory.systemTemp.createTempSync('card-back-');
    addTearDown(() => temp.deleteSync(recursive: true));
    final artwork = '${temp.path}/back.png';
    await _export(artwork, (canvas) {
      canvas.drawColor(const Color(0xff062625), BlendMode.src);
      canvas.clipRRect(_outline);
      _print(canvas, back);
    });
    final result = await Process.run('cwebp', [
      '-quiet',
      '-resize',
      '512',
      '768',
      '-q',
      '94',
      '-m',
      '6',
      '-sharp_yuv',
      artwork,
      '-o',
      'assets/table/card_back.webp',
    ]);
    expect(result.exitCode, 0, reason: result.stderr.toString());
  });
}
