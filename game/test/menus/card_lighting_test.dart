import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mostly_fatal/menus/card_layers.dart';
import 'package:mostly_fatal/menus/card_lighting.dart';

void main() {
  test('Only items need additional light over the shared dungeon', () {
    for (final path in [...defaultFrames.keys, ...frameFlags.keys]) {
      expect(cardLighting(path, onFloor: false), isNull, reason: path);
    }
    for (final entry in cardDetails.entries) {
      final path = entry.key;
      final lighting = isMonsterAsset(path) ? isNull : isNotNull;
      expect(cardLighting(path, onFloor: true), lighting, reason: path);
      expect(cardLighting(path, onFloor: false), lighting, reason: path);
      expect(cardLighting(entry.value.icon, onFloor: false), isNull);
    }
  });

  for (final (asset, contact, cacheWidth) in [
    ('assets/cards/assets/health/apple.png', const Offset(464, 862), null),
    (
      'assets/cards/assets/weapons/short-sword.png',
      const Offset(412, 920),
      512,
    ),
    // This pommel is only 26 source pixels from the bottom edge.
    ('assets/cards/assets/weapons/longsword.png', const Offset(340, 936), 512),
  ]) {
    final details = cardDetails[asset]!;
    testWidgets(
      '${details.title} shares the light and casts a removable shadow',
      (tester) async {
        // Exercise full-resolution Card Builder art and the smaller board cache.
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(512, 768);
        addTearDown(tester.view.reset);
        final background = backgroundForAsset(asset);
        final key = GlobalKey();
        await tester.pumpWidget(SizedBox.expand(key: key));
        await tester.runAsync(() async {
          for (final path in [background, defaultFrames[background]!, asset]) {
            await precacheImage(
              ResizeImage.resizeIfNeeded(cacheWidth, null, AssetImage(path)),
              key.currentContext!,
              onError: (error, stack) => fail('Could not load $path: $error'),
            );
          }
        });

        Future<ByteData> render(String? item) async {
          await tester.pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: RepaintBoundary(
                key: key,
                child: LayeredCard(
                  background: background,
                  frame: defaultFrames[background],
                  entity: item,
                  details: details,
                  overlays: const {},
                  cacheWidth: cacheWidth,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(key),
          );
          final bytes = await tester.runAsync(() async {
            final image = await boundary.toImage();
            try {
              return await image.toByteData();
            } finally {
              image.dispose();
            }
          });
          return bytes!;
        }

        final visible = await render(asset);
        final hidden = await render(null);
        int index(int x, int y) => 4 * ((y ~/ 2) * 512 + x ~/ 2);
        // At this point the unlit and full-beam paintings average
        // RGB (23, 31, 33) and (175, 104, 36) over the 2 × 2 source pixels.
        final beam = index(300, 210);
        const unlit = [23, 31, 33], lit = [175, 104, 36];
        for (var c = 0; c < 3; c++) {
          final expected = unlit[c] + .20 * (lit[c] - unlit[c]);
          expect(visible.getUint8(beam + c), closeTo(expected, 2));
        }
        expect(hidden.getUint32(beam), visible.getUint32(beam));

        // Retain the original golden highlights on the paving.
        final paving = index(570, 986);
        final green = visible.getUint8(paving + 1);
        expect(visible.getUint8(paving), greaterThan(green + 30));
        expect(green, greaterThan(visible.getUint8(paving + 2) + 35));
        expect(hidden.getUint32(paving), visible.getUint32(paving));
        // Both cards use the same cool blue-grey recess.
        final wall = index(742, 354);
        final warmth = visible.getUint8(wall) - visible.getUint8(wall + 2);
        expect(warmth, inInclusiveRange(-25, -1));

        final floor = index(contact.dx.toInt(), contact.dy.toInt());
        expect(visible.getUint8(floor), lessThan(hidden.getUint8(floor) * .75));
        for (final i in [index(12, 360), index(120, 150), index(510, 1050)]) {
          expect(hidden.getUint32(i), visible.getUint32(i));
        }
      },
    );
  }
}
