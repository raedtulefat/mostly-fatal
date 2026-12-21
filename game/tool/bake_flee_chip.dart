// Run flutter test tool/bake_flee_chip.dart with cwebp installed.
// Keep the original red clay artwork as the source. Only the sheet ships.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/painting.dart'
    show Alignment, BoxShadow, LinearGradient, RadialGradient;
import 'package:flutter_test/flutter_test.dart';
import 'package:mostly_fatal/game/dungeon/flee_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Bake both chip faces, wall and shadows into one texture', () async {
    final codec = await instantiateImageCodec(
      File('assets/table/flee_chip.webp').readAsBytesSync(),
    );
    addTearDown(codec.dispose);
    final original = (await codec.getNextFrame()).image;
    addTearDown(original.dispose);
    final source = Rect.fromLTWH(
      0,
      0,
      original.width.toDouble(),
      original.height.toDouble(),
    );
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final print = Paint()..filterQuality = FilterQuality.medium;
    canvas.drawImageRect(original, source, FleeSheet.front, print);
    canvas.drawImageRect(original, source, FleeSheet.back, print);
    final diameter = FleeSheet.back.width * FleeSheet.faceFill;
    final stamp = Rect.fromCenter(
      center: FleeSheet.back.center,
      width: diameter,
      height: diameter,
    );
    canvas.save();
    canvas.translate(stamp.left, stamp.top);
    const _BootStamp().paint(canvas, stamp.size);
    canvas.restore();

    const clay = LinearGradient(
      colors: [
        Color(0xff4c0d04),
        Color(0xffc33e1b),
        Color(0xffa32b12),
        Color(0xff781807),
        Color(0xff4f0c02),
        Color(0xff300500),
      ],
      stops: [0, .18, .31, .60, .87, 1],
    );
    const bevel = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0x98ff9952), Color(0x00ef6c33), Color(0x9a1c0100)],
      stops: [0, .28, 1],
    );
    const cap = FleeSheet.cap, wall = FleeSheet.wall;
    canvas.drawOval(cap, Paint()..shader = clay.createShader(cap));
    final edge = RRect.fromRectAndRadius(wall, const Radius.elliptical(9, 12));
    canvas.drawRRect(edge, Paint()..shader = clay.createShader(wall));
    canvas.drawRRect(edge, Paint()..shader = bevel.createShader(wall));

    void shadow(Rect cell, double span, double blur) {
      final d = cell.width / span;
      final sigma = BoxShadow(blurRadius: d * blur).blurSigma;
      canvas.save();
      canvas.clipRect(cell);
      canvas.drawCircle(
        cell.center,
        d / 2,
        Paint()
          ..color = const Color(0xff0c0300)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
      );
      canvas.restore();
    }

    shadow(FleeSheet.contact, FleeSheet.contactSpan, .065);
    shadow(FleeSheet.diffuse, FleeSheet.diffuseSpan, .365);
    final picture = recorder.endRecording();
    addTearDown(picture.dispose);
    final sheet = await picture.toImage(FleeSheet.width, FleeSheet.height);
    addTearDown(sheet.dispose);
    final bytes = await sheet.toByteData(format: ImageByteFormat.png);
    final temp = Directory.systemTemp.createTempSync('flee-sheet-');
    addTearDown(() => temp.deleteSync(recursive: true));
    final png = File('${temp.path}/sheet.png')
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
    final result = await Process.run('cwebp', [
      '-quiet',
      '-q',
      '96',
      '-m',
      '6',
      '-alpha_q',
      '100',
      png.path,
      '-o',
      FleeSheet.asset,
    ]);
    expect(result.exitCode, 0, reason: result.stderr.toString());
  });
}

/// Keep the original chipped bevel around a pressed, unlettered clay reverse.
class _BootStamp {
  const _BootStamp();

  static final _sole = Path()
    ..moveTo(-6, 4)
    ..lineTo(-8, -9)
    ..lineTo(-6, -15)
    ..lineTo(-1, -18)
    ..lineTo(4, -17)
    ..lineTo(8, -12)
    ..lineTo(8, -6)
    ..lineTo(6, 4)
    ..close()
    ..moveTo(-6, 7)
    ..lineTo(6, 7)
    ..lineTo(5, 14)
    ..lineTo(2, 17)
    ..lineTo(-2, 17)
    ..lineTo(-5, 14)
    ..close();

  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100);
    const centre = Offset(49.5, 48.5);
    const inset = RadialGradient(
      center: Alignment(-.25, -.26),
      radius: .72,
      colors: [Color(0xffb02a0d), Color(0xff710f04), Color(0xff390703)],
    );
    final field = Rect.fromCircle(center: centre, radius: 38);
    canvas.drawOval(field, Paint()..shader = inset.createShader(field));
    final ink = Paint();
    for (final (x, y, angle) in const [(39.0, 42.0, -.25), (60.0, 55.0, .23)]) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      canvas.drawPath(_sole, ink..color = const Color(0xffda5024));
      canvas.translate(-.6, -1.6);
      canvas.drawPath(_sole, ink..color = const Color(0xff4e0b04));
      canvas.restore();
    }
    canvas.restore();
  }
}
