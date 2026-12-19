import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/menus/card_builder.dart';
import 'package:mostly_fatal/menus/card_layers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Silver Ash retains grey stone and warm oak before lighting', () async {
    // The colour studies all use the same asset name once bundled.
    final bytes = await rootBundle.load(healthBackground);
    final image = await decodeImageFromList(bytes.buffer.asUint8List());
    addTearDown(image.dispose);
    expect((image.width, image.height), (1024, 1536));
    final pixels = (await image.toByteData())!;

    // The renderer adds gold to the shaft and paving when composing a card.
    for (final (x, y) in [(287, 197), (512, 512), (368, 920)]) {
      final i = 4 * (y * image.width + x);
      final red = pixels.getUint8(i);
      expect(
        pixels.getUint8(i + 1),
        closeTo(red, 5),
        reason: 'Green at $x, $y',
      );
      expect(pixels.getUint8(i + 2), closeTo(red, 5), reason: 'Blue at $x, $y');
    }
    final oak = 4 * (1074 * image.width + 160);
    expect(pixels.getUint8(oak), greaterThan(pixels.getUint8(oak + 2) + 30));
  });

  for (final size in [const Size(840, 540), const Size(300, 450)]) {
    testWidgets(
      'Backgrounds change the ink and preserve the artwork at $size',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'cardBuilder.defaultType': 'Monsters',
        });
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox.fromSize(
                size: size,
                child: const CardBuilderTab(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final preview = find.byType(LayeredCard);
        final initial = tester.widget<LayeredCard>(preview);
        expect(
          initial.background,
          'assets/cards/backgrounds/enemy-default.png',
        );
        await tester.tap(find.text('Backgrounds'));
        await tester.pumpAndSettle();

        for (final (name, ink) in [
          ('weapons-default', const Color(0xffffe6b8)),
          ('enemy-default', const Color(0xff321504)),
          ('health-default', const Color(0xffffe6b8)),
          ('enemy-default', const Color(0xff321504)),
        ]) {
          final divider = find.byKey(const ValueKey('slab-divider'));
          final previous = tester.widget<CustomPaint>(divider).painter!;
          final choice = find.text(name);
          await tester.ensureVisible(choice);
          await tester.pumpAndSettle();
          await tester.tap(choice);
          await tester.pumpAndSettle();

          final image = tester.widget<Image>(
            find.byKey(const ValueKey('card-preview')),
          );
          expect(
            (image.image as AssetImage).assetName,
            'assets/cards/backgrounds/$name.png',
          );
          expect(tester.widget<LayeredCard>(preview).entity, initial.entity);
          expect(
            tester.widget<LayeredCard>(preview).details,
            same(initial.details),
          );
          expect(
            find.bySemanticsLabel('Monster'),
            name == 'enemy-default' ? findsOneWidget : findsNothing,
          );
          expect(
            find.bySemanticsLabel('Weapon'),
            name == 'weapons-default' ? findsOneWidget : findsNothing,
          );
          expect(
            find.descendant(
              of: preview,
              matching: find.bySemanticsLabel('Health'),
            ),
            name == 'health-default' ? findsOneWidget : findsNothing,
          );
          if (name == 'health-default') {
            expect(
              find.byWidgetPredicate(
                (widget) =>
                    widget is CardArtImage && widget.asset == healthBackground,
              ),
              findsNWidgets(2),
            );
          }
          for (final value in [
            initial.details.title,
            initial.details.flavour,
          ]) {
            final label = find.descendant(
              of: preview,
              matching: find.text(value),
            );
            expect(tester.widget<Text>(label).style?.color, ink);
          }
          expect(
            tester
                .widget<CustomPaint>(divider)
                .painter!
                .shouldRepaint(previous),
            isTrue,
          );
        }
      },
    );

    testWidgets('Monster gallery selects extracted assets at $size', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'cardBuilder.defaultType': 'Monsters',
        'cardBuilder.showAssetsMenu': true,
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: size.width,
              height: size.height,
              child: const CardBuilderTab(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tapLabel(String label) async {
        final target = find
            .descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.text(label),
            )
            .first;
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      final gallery = find.byType(GridView);
      for (final monster in monsterDetails.values) {
        expect(
          find.descendant(of: gallery, matching: find.text(monster.title)),
          findsOneWidget,
          reason: monster.title,
        );
      }
      final sortedEntries = monsterDetails.entries.toList()
        ..sort((a, b) {
          final power = a.value.power.compareTo(b.value.power);
          return power != 0 ? power : a.key.compareTo(b.key);
        });
      final galleryNames = tester
          .widgetList<Text>(
            find.descendant(of: gallery, matching: find.byType(Text)),
          )
          .map((text) => text.data)
          .toList();
      expect(galleryNames, sortedEntries.map((e) => e.value.title).toList());

      await tapLabel('Assets');
      final positions = <double>[];
      for (final entry in sortedEntries) {
        positions.add(
          tester
              .getTopLeft(find.byKey(ValueKey('asset-choice-${entry.key}')))
              .dy,
        );
      }
      for (var i = 1; i < positions.length; i++) {
        expect(positions[i], greaterThan(positions[i - 1]));
      }
      await tapLabel('Assets');
      expect(find.text('enemy-default'), findsNothing);
      final entity = find.byKey(const ValueKey('entity-preview'));
      final initial = tester.widget<CardEntityArt>(entity).asset;
      expect(monsterDetails.keys, contains(initial));
      if (monsterDetails[initial]!.title == 'Goblin') await tapLabel('Goblin');
      await tapLabel('Goblin');
      expect(entity, findsOneWidget);
      expect(
        tester.widget<CardEntityArt>(entity).asset,
        'assets/cards/assets/monsters/goblin.png',
      );
      expect(
        (tester.widget<Image>(find.byKey(const ValueKey('card-preview'))).image
                as AssetImage)
            .assetName,
        'assets/cards/backgrounds/enemy-default.png',
      );
      final goblinImage = find.descendant(
        of: entity,
        matching: find.byType(Image),
      );
      final sharedRect = tester.getRect(goblinImage);
      final widget = tester.widget<Image>(goblinImage);
      expect(widget.fit, BoxFit.contain);
      expect(widget.alignment, Alignment.bottomCenter);
      await tapLabel('Rat');
      final ratImage = find.descendant(
        of: entity,
        matching: find.byType(Image),
      );
      expect(tester.getRect(ratImage), sharedRect);
      expect(
        tester.widget<CardEntityArt>(entity).asset,
        'assets/cards/assets/monsters/rat.png',
      );
      await tapLabel('Rat');
      expect(entity, findsNothing);

      await tapLabel('Mummy');
      final mummy = tester.widget<LayeredCard>(find.byType(LayeredCard));
      expect(mummy.entity, 'assets/cards/assets/monsters/mummy.png');
      expect(mummy.background, enemyBackground);
      expect(mummy.details.icon, 'assets/cards/overlays/skull.png');
      expect(mummy.details.power, 6);
      expect(
        mummy.details.flavour,
        "Di ebtadet teshokk en shakhabeet el-heetan di heyya elli betlemm el-naas!",
      );
      expect(
        find.descendant(
          of: find.byType(LayeredCard),
          matching: find.text(mummy.details.flavour),
        ),
        findsOneWidget,
      );

      final poses = find.byWidgetPredicate(
        (widget) => widget is CardArtImage && widget.asset == mummy.entity,
      );
      expect(poses, findsNWidgets(2)); // Preview and monster thumbnail.
      await tapLabel('Assets');
      final assetChoice = find.byKey(ValueKey('asset-choice-${mummy.entity}'));
      for (final surface in [entity, gallery, assetChoice]) {
        final frame = find.descendant(of: surface, matching: poses);
        expect(frame, findsOneWidget);
        final figure = find.descendant(of: frame, matching: find.byType(Image));
        expect(figure, findsOneWidget); // Mummy stands without a separate prop.
        expect(tester.widget<Image>(figure).fit, BoxFit.contain);
      }
      await tapLabel('Assets');
      await tapLabel('Mummy');
      expect(entity, findsNothing);
      expect(poses, findsOneWidget); // Only the gallery thumbnail remains.

      for (final (name, scale, panY) in [
        ('Mummy', 0.92, 54),
        ('Minotaur', 0.93, 24),
        ('Demon Lord', 1.05, -76),
      ]) {
        await tapLabel(name);
        final asset = tester.widget<CardEntityArt>(entity).asset;
        expect(monsterDetails[asset]!.title, name);
        final artwork = find.byWidgetPredicate(
          (widget) => widget is CardArtImage && widget.asset == asset,
        );
        expect(artwork, findsNWidgets(2)); // Preview and gallery thumbnail.
        for (final frame in [artwork.first, artwork.last]) {
          final box = tester.getRect(frame);
          final fitted = applyBoxFit(
            BoxFit.contain,
            const Size(1024, 1536),
            box.size,
          ).destination;
          final image = tester.getRect(
            find.descendant(of: frame, matching: find.byType(Image)),
          );
          expect(image.height, closeTo(fitted.height * scale, 0.01));
          expect(image.center.dx, closeTo(box.center.dx, 0.01));
          expect(
            image.center.dy - box.center.dy,
            closeTo(fitted.height * panY / 1536, 0.01),
          );
        }
      }
    });
  }
}
