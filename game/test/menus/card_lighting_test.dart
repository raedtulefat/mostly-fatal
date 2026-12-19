import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mostly_fatal/menus/card_layers.dart';
import 'package:mostly_fatal/menus/card_lighting.dart';

void main() {
  test('Only the chest scenes and their items receive the extra light', () {
    for (final path in [healthBackground, weaponsBackground]) {
      expect(cardLighting(path, onFloor: false), isNotNull);
    }
    for (final entry in cardDetails.entries) {
      final path = entry.key;
      final lighting = isMonsterAsset(path) ? isNull : isNotNull;
      expect(cardLighting(path, onFloor: true), lighting, reason: path);
      expect(cardLighting(path, onFloor: false), lighting, reason: path);
      expect(cardLighting(entry.value.icon, onFloor: false), isNull);
    }
    expect(cardLighting(enemyBackground, onFloor: false), isNull);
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
          for (final path in [background, asset]) {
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
        for (final i in [index(300, 210), index(350, 986)]) {
          // The upper-left beam and the lit cobbles both pick up gold.
          final red = visible.getUint8(i);
          final green = visible.getUint8(i + 1);
          final blue = visible.getUint8(i + 2);
          expect(red, greaterThan(green + 30));
          expect(green, greaterThan(blue + 35));
          expect(hidden.getUint32(i), visible.getUint32(i));
        }
        // Unlit stone remains grey on Health and blue-grey on Weapons.
        final wall = index(742, 354);
        final warmth = visible.getUint8(wall) - visible.getUint8(wall + 2);
        expect(warmth.abs(), lessThan(20));
        if (background == weaponsBackground) expect(warmth, lessThan(0));

        final floor = index(contact.dx.toInt(), contact.dy.toInt());
        expect(visible.getUint8(floor), lessThan(hidden.getUint8(floor) * .75));
        for (final i in [index(12, 360), index(120, 150), index(510, 1050)]) {
          expect(hidden.getUint32(i), visible.getUint32(i));
        }
      },
    );
  }
}
