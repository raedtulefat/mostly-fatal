import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart' show AssetManifest, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/game/dungeon/card_stock.dart' show cardBackAsset;
import 'package:mostly_fatal/menus/card_builder.dart';
import 'package:mostly_fatal/menus/card_layers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<ByteData> pixels(String path, {int width = 1024}) async {
    final bytes = await rootBundle.load(path);
    final image = await decodeImageFromList(bytes.buffer.asUint8List());
    addTearDown(image.dispose);
    expect((image.width, image.height), (width, width * 3 ~/ 2));
    return (await image.toByteData())!;
  }

  test('Both gold lines follow the paper through all four corners', () async {
    const width = 512;
    const radius = width * cardCornerFraction;
    final back = await pixels(cardBackAsset, width: width);
    // Read the two gold bands and the teal gap at the same distances
    // from the cut edge, from a straight side through to the next side.
    for (var step = 0; step <= 6; step++) {
      final angle = step * math.pi / 12;
      for (final inset in [4.0, 9.0, 14.0, 19.0, 23.5]) {
        final x = (radius - (radius - inset) * math.cos(angle)).floor();
        final y = (radius - (radius - inset) * math.sin(angle)).floor();
        final gold = inset == 9 || inset == 19;
        for (final u in [x, width - 1 - x]) {
          for (final v in [y, width * 3 ~/ 2 - 1 - y]) {
            final red = back.getUint8(4 * (v * width + u));
            expect(
              red,
              gold ? greaterThan(90) : lessThan(70),
              reason: '($u, $v)',
            );
          }
        }
      }
    }
  });

  test('The four scenes share Primary and all three frames fit', () async {
    final assets = (await AssetManifest.loadFromAssetBundle(rootBundle))
        .listAssets();
    expect(
      assets.where((p) => p.startsWith('assets/cards/backgrounds/')),
      unorderedEquals([
        primaryBackground,
        enemyBackground,
        healthBackground,
        weaponsBackground,
      ]),
    );
    expect(
      assets.where((p) => p.startsWith('assets/cards/frames/')),
      unorderedEquals([monsterFrame, healthFrame, weaponFrame]),
    );
    final primary = await pixels(primaryBackground);
    ByteData? firstChest;
    int index(int x, int y) => 4 * (y * 1024 + x);
    for (var i = index(0, 1128); i < primary.lengthInBytes; i += 4) {
      if (primary.getUint32(i) != 0x000000ff)
        fail('Primary must be black below the paving');
    }
    for (final path in [enemyBackground, healthBackground, weaponsBackground]) {
      final scene = await pixels(path);
      final cutoff = index(0, path == enemyBackground ? 1104 : 1013);
      expect(
        listEquals(
          Uint8List.sublistView(primary, 0, cutoff),
          Uint8List.sublistView(scene, 0, cutoff),
        ),
        isTrue,
        reason: path,
      );
      if (path == enemyBackground) {
        expect(scene.getUint8(index(512, 1400)), greaterThan(180));
      } else {
        final oak = index(520, 1042);
        expect(scene.getUint8(oak), greaterThan(scene.getUint8(oak + 2) + 30));
        if (firstChest != null) {
          expect(
            listEquals(
              Uint8List.sublistView(firstChest, cutoff),
              Uint8List.sublistView(scene, cutoff),
            ),
            isTrue,
            reason: 'The two chests must match when their frames are hidden.',
          );
        }
        firstChest = scene;
      }
    }
    for (final path in frameFlags.keys) {
      final frame = await pixels(path);
      // The diagonal passes through clear space, the curved band, then
      // the opening. Clipping a square frame would lose the middle sample.
      for (final d in [9, 27, 40]) {
        for (final x in [d, 1023 - d]) {
          for (final y in [d, 1535 - d]) {
            expect(
              frame.getUint8(index(x, y) + 3),
              d == 27 ? 255 : 0,
              reason: '$path ($x, $y)',
            );
          }
        }
      }
      for (final centre in [120, 903]) {
        for (final x in [centre - 60, centre, centre + 60]) {
          for (var y = 8; y <= 50; y++) {
            expect(
              frame.getUint8(index(x, y) + 3),
              255,
              reason: '$path flag gap at ($x, $y)',
            );
          }
        }
      }
      for (final p in [
        index(10, 800),
        index(1016, 600),
        index(121, 130),
        index(903, 129),
      ]) {
        expect(frame.getUint8(p + 3), 255, reason: path);
      }
      for (final p in [
        index(121, 260),
        index(903, 260),
        index(512, 720),
        index(512, 1400),
      ]) {
        expect(frame.getUint8(p + 3), 0, reason: path);
      }
    }
    for (final card in DungeonCard.deck) {
      expect(
        frameFlags[card.frame]!.asset,
        card.details.icon,
        reason: card.name,
      );
    }
  });

  for (final size in const [Size(840, 540), Size(390, 844), Size(280, 450)]) {
    testWidgets('Flags and Borders can be swapped or removed at $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: CardBuilderTab())),
      );
      await tester.pumpAndSettle();
      final preview = find.byType(LayeredCard);
      LayeredCard card() => tester.widget<LayeredCard>(preview);
      final initial = card();
      final backgrounds = find.text('Backgrounds');
      final frames = find.text('Flags and Borders');
      expect(
        tester.getTopLeft(frames).dy,
        greaterThan(tester.getTopLeft(backgrounds).dy),
      );
      expect(
        tester.getTopLeft(frames).dy,
        lessThan(tester.getTopLeft(find.text('Card gallery')).dy),
      );
      Finder choice(String path) => find.byKey(ValueKey('choice-$path'));
      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await tap(backgrounds);
      expect(
        tester
            .widgetList<Text>(
              find.descendant(
                of: find.byType(GridView).first,
                matching: find.byType(Text),
              ),
            )
            .map((t) => t.data),
        ['primary', 'enemy-default', 'health-default', 'weapons-default'],
      );
      final rows = <double, int>{};
      for (final path in defaultFrames.keys) {
        final row = tester.getTopLeft(choice(path)).dy;
        rows.update(row, (n) => n + 1, ifAbsent: () => 1);
      }
      expect(rows.values, size.width == 280 ? [2, 2] : [4]);
      await tap(choice(primaryBackground));
      expect(card().frame, isNull);
      expect(card().entity, initial.entity);
      expect(find.byKey(const ValueKey('frame-preview')), findsNothing);
      expect(find.byKey(const ValueKey('slab-divider')), findsNothing);
      expect(
        find.descendant(of: preview, matching: find.byType(Text)),
        findsNothing,
      );
      await tap(frames);
      final galleryBottom = tester
          .getBottomLeft(find.byType(SingleChildScrollView).first)
          .dy;
      for (final path in frameFlags.keys) {
        expect(
          tester.getBottomLeft(choice(path)).dy,
          lessThanOrEqualTo(galleryBottom),
        );
      }
      for (final frame in [monsterFrame, healthFrame, weaponFrame]) {
        await tap(choice(frame));
        expect(card().background, primaryBackground);
        expect(card().frame, frame);
        expect(card().details, same(initial.details));
        expect(card().entity, initial.entity);
        expect(
          tester.widget<Semantics>(choice(frame)).properties.selected,
          isTrue,
        );
        final trim = tester.widget<Image>(
          find.byKey(const ValueKey('frame-preview')),
        );
        expect((trim.image as AssetImage).assetName, frame);
        expect(
          find.descendant(
            of: preview,
            matching: find.bySemanticsLabel(frameFlags[frame]!.category),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: preview,
            matching: find.text('${initial.details.power}'),
          ),
          findsOneWidget,
        );
      }

      // A hand-picked frame stays put across panels. Selecting it again
      // removes both flags without taking the caption or illustration away.
      await tap(choice(enemyBackground));
      expect(card().frame, weaponFrame);
      expect(card().background, enemyBackground);
      expect(find.byKey(const ValueKey('slab-divider')), findsOneWidget);
      await tap(choice(weaponFrame));
      expect(card().frame, isNull);
      expect(card().entity, initial.entity);
      expect(find.byKey(const ValueKey('frame-preview')), findsNothing);
      expect(
        find.descendant(
          of: preview,
          matching: find.text('${initial.details.power}'),
        ),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('slab-divider')), findsOneWidget);
      await tap(find.text('Monsters'));
      await tap(choice(monsterDetails.keys.first));
      expect(card().frame, monsterFrame);
      expect(card().background, enemyBackground);
      expect(card().details.title, 'Rat');
    });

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
