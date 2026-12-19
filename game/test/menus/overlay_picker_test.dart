import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/menus/card_builder.dart';
import 'package:mostly_fatal/menus/card_layers.dart';
import 'package:shared_preferences/shared_preferences.dart';

extension on WidgetTester {
  Future<void> openCardBuilder(double width) async {
    await pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: width,
            height: 500,
            child: const CardBuilderTab(),
          ),
        ),
      ),
    );
    await pumpAndSettle();
  }

  Future<void> tapVisible(Finder target) async {
    await ensureVisible(target);
    await pumpAndSettle();
    await tap(target);
    await pumpAndSettle();
  }

  void expectArtFraming(String path, {required double scale, double panY = 0}) {
    final art = find.byWidgetPredicate(
      (widget) => widget is CardArtImage && widget.asset == path,
    );
    expect(art, findsNWidgets(2)); // Card and gallery or Assets thumbnail.
    for (final frame in [art.first, art.last]) {
      final box = getRect(frame);
      final fitted = applyBoxFit(
        BoxFit.contain,
        const Size(1024, 1536),
        box.size,
      ).destination;
      final image = getRect(
        find.descendant(of: frame, matching: find.byType(Image)),
      );
      expect(image.width, closeTo(fitted.width * scale, .01));
      expect(image.height, closeTo(fitted.height * scale, .01));
      final centre = box.center + Offset(0, panY * fitted.height / 1536);
      expect((image.center - centre).distance, lessThan(.01));
    }
  }
}

void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({
      'cardBuilder.defaultType': 'Monsters',
      'cardBuilder.showAssetsMenu': true,
      'cardBuilder.showOverlaysMenu': true,
    }),
  );

  testWidgets('Unknown saved types fall back to Health', (tester) async {
    SharedPreferences.setMockInitialValues({
      'cardBuilder.defaultType': 'Unknown',
      'cardBuilder.showAssetsMenu': true,
    });
    await tester.openCardBuilder(780);
    expect(find.text('Open Health first'), findsOneWidget);
    final preview = tester.widget<LayeredCard>(find.byType(LayeredCard));
    expect(healthDetails, contains(preview.entity));
    expect(preview.background, healthBackground);
    expect(find.text('Overlays'), findsNothing);
    expect(find.text('Assets'), findsOneWidget);
    expect(
      tester.widget<LayeredCard>(find.byType(LayeredCard)).overlays,
      unorderedEquals(CardOverlay.values),
    );
  });

  for (final width in [300.0, 780.0]) {
    testWidgets(
      'Menu toggles hide entire sections without editing the card at $width',
      (tester) async {
        await tester.openCardBuilder(width);
        final tap = tester.tapVisible;
        final assets = find.text('Assets menu');
        final overlays = find.text('Overlays menu');
        final first = find.byTooltip('Default open type');
        final card = find.byType(LayeredCard);
        final initial = tester.widget<LayeredCard>(card);
        final assetChoice = find.byKey(
          ValueKey('asset-choice-${initial.entity}'),
        );
        final power = find.byKey(const ValueKey('visible-power'));
        for (final option in [assets, overlays, first]) {
          for (final heading in ['Card Building', 'Gallery']) {
            expect(
              tester.getBottomLeft(option).dy,
              lessThanOrEqualTo(tester.getTopLeft(find.text(heading)).dy),
            );
          }
        }

        await tap(find.text('Overlays'));
        await tap(power);
        await tap(find.text('Assets'));

        void checkMenus({
          required bool showAssets,
          required bool showOverlays,
        }) {
          expect(
            find.text('Assets'),
            showAssets ? findsOneWidget : findsNothing,
          );
          expect(assetChoice, showAssets ? findsOneWidget : findsNothing);
          expect(
            find.text('Overlays'),
            showOverlays ? findsOneWidget : findsNothing,
          );
          expect(power, showOverlays ? findsOneWidget : findsNothing);
          expect(find.text('Backgrounds'), findsOneWidget);
          expect(find.byType(GridView), findsOneWidget);
          final preview = tester.widget<LayeredCard>(card);
          expect(preview.background, initial.background);
          expect(preview.entity, initial.entity);
          expect(preview.details, initial.details);
          expect(preview.overlays, {
            CardOverlay.title,
            CardOverlay.flavour,
            CardOverlay.type,
          });
          expect(find.byKey(const ValueKey('entity-preview')), findsOneWidget);
          expect(find.bySemanticsLabel('Monster'), findsOneWidget);
          expect(find.byKey(const ValueKey('slab-divider')), findsOneWidget);
        }

        checkMenus(showAssets: true, showOverlays: true);
        await tap(assets);
        checkMenus(showAssets: false, showOverlays: true);
        await tap(overlays);
        checkMenus(showAssets: false, showOverlays: false);
        await tap(assets);
        checkMenus(showAssets: true, showOverlays: false);
        await tap(overlays);
        checkMenus(showAssets: true, showOverlays: true);
        expect(tester.widget<Checkbox>(power).value, isFalse);
      },
    );

    testWidgets('Default card type survives reopening at $width', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await tester.openCardBuilder(width);
      final tap = tester.tapVisible;
      expect(find.text('Open Health first'), findsOneWidget);
      expect(find.byType(GridView), findsOneWidget);
      expect(find.text('Assets'), findsNothing);
      expect(find.text('Overlays'), findsNothing);
      expect(find.text('Backgrounds'), findsOneWidget);
      final initial = tester.widget<LayeredCard>(find.byType(LayeredCard));
      expect(healthDetails, contains(initial.entity));
      expect(initial.background, healthBackground);
      expect(initial.details, same(healthDetails[initial.entity]));
      expect(initial.overlays, unorderedEquals(CardOverlay.values));
      expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);

      await tap(find.text('Overlays menu'));
      for (final type in ['Weapons', 'Health', 'Monsters']) {
        await tap(find.byTooltip('Default open type'));
        await tap(find.widgetWithText(CheckedPopupMenuItem<String>, type));
        void checkGallery() {
          expect(find.text('Open $type first'), findsOneWidget);
          final grid = find.byType(GridView);
          expect(grid, findsOneWidget);
          final tiles = find.descendant(of: grid, matching: find.byType(Text));
          expect(tiles, findsNWidgets(type == 'Monsters' ? 26 : 9));
          expect(tester.widget<Text>(tiles.first).data, switch (type) {
            'Weapons' => 'Dagger',
            'Health' => 'Apple',
            _ => 'Rat',
          });
        }

        checkGallery();
        // Browsing other groups must not replace the explicit default.
        await tap(find.text(type));
        await tap(find.text(type == 'Monsters' ? 'Health' : 'Monsters'));
        await tester.pumpWidget(const SizedBox.shrink());
        // Re-read the backing store, discarding the in-process preference cache.
        SharedPreferences.resetStatic();
        await tester.openCardBuilder(width);
        checkGallery();
        final reopened = tester.widget<LayeredCard>(find.byType(LayeredCard));
        if (type == 'Weapons') {
          expect(reopened.entity, startsWith('assets/cards/assets/weapons/'));
          expect(reopened.background, weaponsBackground);
          expect(find.bySemanticsLabel('Weapon'), findsOneWidget);
        } else if (type == 'Health') {
          expect(healthDetails, contains(reopened.entity));
          expect(reopened.background, healthBackground);
          expect(reopened.details, same(healthDetails[reopened.entity]));
        } else {
          expect(monsterDetails, contains(reopened.entity));
        }
        expect(find.text('Assets'), findsNothing);
        expect(find.text('Overlays'), findsOneWidget);
      }
    });

    testWidgets('Weapon gallery and assets share all nine cards at $width', (
      tester,
    ) async {
      await tester.openCardBuilder(width);
      final tap = tester.tapVisible;
      final card = find.byType(LayeredCard);
      LayeredCard preview() => tester.widget<LayeredCard>(card);
      final monster = preview().details;
      await tap(find.text('Monsters'));
      await tap(find.text('Weapons'));

      const names = [
        'Dagger',
        'Short Sword',
        'War Axe',
        'Morning Star',
        'Longsword',
        'Warhammer',
        'Battle Axe',
        'Greatsword',
        'Dragon Slayer',
      ];
      final grid = find.byType(GridView);
      final tiles = find.descendant(of: grid, matching: find.byType(Text));
      expect(tester.widgetList<Text>(tiles).map((t) => t.data), names);
      expect(weaponDetails, hasLength(names.length));

      void checkWeapon(int index) {
        final selected = preview();
        final path = selected.entity!;
        final details = selected.details;
        expect(weaponDetails[path], same(details));
        expect(details.title, names[index]);
        expect(details.power, index + 2);
        expect(selected.background, weaponsBackground);
        expect(find.bySemanticsLabel('Weapon'), findsOneWidget);
        expect(find.bySemanticsLabel('Monster'), findsNothing);
        expect(
          tester
              .widget<CardEntityArt>(
                find.byKey(const ValueKey('entity-preview')),
              )
              .asset,
          path,
        );
        tester.expectArtFraming(path, scale: .7);
        for (final text in [
          details.title,
          details.flavour,
          '${details.power}',
        ]) {
          final label = find.descendant(of: card, matching: find.text(text));
          expect(
            tester.widget<Text>(label).style?.color,
            const Color(0xffffe6b8),
          );
        }
        expect(tester.takeException(), isNull);
      }

      for (var i = 0; i < names.length; i++) {
        await tap(tiles.at(i));
        checkWeapon(i);
      }
      await tap(tiles.last);
      expect(preview().entity, isNull);
      expect(preview().details.title, 'Dragon Slayer');
      expect(preview().details.power, 10);
      expect(find.bySemanticsLabel('Weapon'), findsOneWidget);
      await tap(find.text('Weapons'));
      await tap(find.text('Assets'));
      final assets = weaponDetails.keys
          .map((path) => find.byKey(ValueKey('asset-choice-$path')))
          .toList();
      for (var i = 0; i < assets.length; i++) {
        if (i > 0) {
          expect(
            tester.getTopLeft(assets[i]).dy,
            greaterThan(tester.getTopLeft(assets[i - 1]).dy),
          );
        }
        await tap(
          find.descendant(of: assets[i], matching: find.text(names[i])),
        );
        checkWeapon(i);
      }
      await tap(find.text('Assets'));
      await tap(find.text('Monsters'));
      await tap(find.descendant(of: grid, matching: find.text(monster.title)));
      expect(preview().background, enemyBackground);
      expect(preview().details, same(monster));
      expect(find.bySemanticsLabel('Monster'), findsOneWidget);
      expect(find.bySemanticsLabel('Weapon'), findsNothing);
    });

    testWidgets('Health and Assets select all nine items at $width', (
      tester,
    ) async {
      await tester.openCardBuilder(width);
      final tap = tester.tapVisible;
      final card = find.byType(LayeredCard);
      final grid = find.byType(GridView);
      LayeredCard preview() => tester.widget<LayeredCard>(card);
      await tap(find.text('Monsters'));
      await tap(find.text('Health'));
      const names = [
        'Apple',
        'Cheese',
        'Bread',
        'Healing Herbs',
        'Roasted Drumstick',
        'Health Potion',
        'Elixir of Life',
        'Ambrosia',
        'Dragon Heart',
      ];
      final tiles = find.descendant(of: grid, matching: find.byType(Text));
      expect(tester.widgetList<Text>(tiles).map((t) => t.data), names);
      expect(healthDetails, hasLength(names.length));
      expect(cardDetails, hasLength(44));

      void checkItem(int index) {
        final selected = preview();
        final path = selected.entity!;
        final details = selected.details;
        expect(selected.background, healthBackground);
        expect(details, same(healthDetails[path]));
        expect(details.title, names[index]);
        expect(details.power, index + 2);
        expect(details.icon, 'assets/cards/overlays/heart.png');
        expect(
          find.descendant(of: card, matching: find.bySemanticsLabel('Health')),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('Monster'), findsNothing);
        expect(find.bySemanticsLabel('Weapon'), findsNothing);
        // Keep 30% of the 228.8 px drop and preserve each item's framing.
        tester.expectArtFraming(
          path,
          scale: (details.framing?.scale ?? 1) * .6,
          panY: 68.64 + (details.framing?.panY ?? 0) * .6,
        );
        for (final value in [
          details.title,
          details.flavour,
          '${details.power}',
        ]) {
          final label = find.descendant(of: card, matching: find.text(value));
          expect(
            tester.widget<Text>(label).style?.color,
            const Color(0xffffe6b8),
          );
        }
        expect(tester.takeException(), isNull);
      }

      for (var i = 0; i < names.length; i++) {
        await tap(tiles.at(i));
        checkItem(i);
      }
      final last = preview().details;
      await tap(tiles.last);
      expect(preview().entity, isNull);
      expect(preview().details, same(last));
      expect(preview().background, healthBackground);
      expect(find.byKey(const ValueKey('entity-preview')), findsNothing);
      expect(
        find.descendant(of: card, matching: find.text('10')),
        findsOneWidget,
      );
      await tap(find.text('Health'));
      await tap(find.text('Assets'));
      var lastY = double.negativeInfinity;
      for (final (i, path) in healthDetails.keys.indexed) {
        final item = find.byKey(ValueKey('asset-choice-$path'));
        final y = tester.getTopLeft(item).dy;
        expect(y, greaterThan(lastY));
        await tap(find.descendant(of: item, matching: find.text(names[i])));
        lastY = tester.getTopLeft(item).dy;
        checkItem(i);
      }
      await tap(find.text('Assets'));
      await tap(find.text('Weapons'));
      await tap(find.descendant(of: grid, matching: find.text('Dagger')));
      expect(preview().background, weaponsBackground);
      expect(find.bySemanticsLabel('Weapon'), findsOneWidget);
      await tap(find.text('Health'));
      await tap(find.descendant(of: grid, matching: find.text('Apple')));
      checkItem(0);
    });

    testWidgets('Health heart follows the chest and type controls at $width', (
      tester,
    ) async {
      await tester.openCardBuilder(width);
      final tap = tester.tapVisible;
      LayeredCard preview() =>
          tester.widget<LayeredCard>(find.byType(LayeredCard));
      await tap(find.text('Weapons'));
      final dagger = find.descendant(
        of: find.byType(GridView),
        matching: find.text('Dagger'),
      );
      await tap(dagger);
      final initial = preview();
      expect(initial.background, weaponsBackground);
      expect(find.bySemanticsLabel('Weapon'), findsOneWidget);
      final centre = tester.getCenter(find.bySemanticsLabel('Weapon'));
      final heart = find.descendant(
        of: find.byType(LayeredCard),
        matching: find.bySemanticsLabel('Health'),
      );
      await tap(find.text('Backgrounds'));
      await tap(find.text('health-default'));
      expect(preview().background, healthBackground);
      expect(preview().entity, initial.entity);
      expect(preview().details, same(initial.details));
      expect(find.bySemanticsLabel('Weapon'), findsNothing);
      expect(find.bySemanticsLabel('Monster'), findsNothing);
      expect(heart, findsOneWidget);
      final symbol = find.ancestor(of: heart, matching: find.byType(Image));
      expect(
        (tester.widget<Image>(symbol).image as AssetImage).assetName,
        'assets/cards/overlays/heart.png',
      );
      expect(tester.getSize(heart), const Size.square(96));
      expect((tester.getCenter(heart) - centre).distance, lessThan(0.01));
      await tap(find.text('Overlays'));
      await tap(find.text('Type flag'));
      final check = find.byKey(const ValueKey('visible-type'));
      await tap(find.text('Heart'));
      expect(heart, findsNothing);
      expect(tester.widget<Checkbox>(check).value, isFalse);
      await tap(check);
      expect(heart, findsOneWidget);
      await tap(find.byKey(const ValueKey('size-type')));
      expect(tester.getSize(heart), isNot(const Size.square(96)));
      expect((tester.getCenter(heart) - centre).distance, lessThan(0.01));
      await tap(find.byTooltip('Reset type flag size'));
      expect(tester.getSize(heart), const Size.square(96));
      expect((tester.getCenter(heart) - centre).distance, lessThan(0.01));
      await tap(find.text('weapons-default'));
      expect(heart, findsNothing);
      expect(find.bySemanticsLabel('Weapon'), findsOneWidget);
      await tap(dagger);
      expect(preview().entity, isNull);
      await tap(find.text('health-default'));
      expect(preview().entity, isNull);
      expect(preview().details, same(initial.details));
      expect(find.bySemanticsLabel('Weapon'), findsNothing);
      expect(heart, findsOneWidget);
      await tap(find.text('enemy-default'));
      expect(heart, findsNothing);
      await tap(find.text('health-default'));
      expect(heart, findsOneWidget);
    });

    testWidgets('Weapon flag follows the background at $width', (tester) async {
      await tester.openCardBuilder(width);
      final tap = tester.tapVisible;

      final card = find.byType(LayeredCard);
      final initial = tester.widget<LayeredCard>(card);
      final skull = find.bySemanticsLabel('Monster');
      final swords = find.bySemanticsLabel('Weapon');
      final centre = tester.getCenter(skull);
      await tap(find.text('Backgrounds'));
      await tap(find.text('weapons-default'));
      expect(skull, findsNothing);
      expect(tester.widget<LayeredCard>(card).entity, initial.entity);
      final symbol = find.ancestor(of: swords, matching: find.byType(Image));
      expect(
        (tester.widget<Image>(symbol).image as AssetImage).assetName,
        'assets/cards/overlays/crossed_swords.png',
      );
      expect(tester.getSize(swords), const Size.square(96));
      expect((tester.getCenter(swords) - centre).distance, lessThan(0.01));
      await tap(find.text('Overlays'));
      await tap(find.text('Type flag'));
      await tap(find.text('Crossed swords'));
      expect(swords, findsNothing);
      await tap(find.byKey(const ValueKey('visible-type')));
      expect(swords, findsOneWidget);
      await tap(find.byKey(const ValueKey('size-type')));
      expect(tester.getSize(swords), isNot(const Size.square(96)));
      expect((tester.getCenter(swords) - centre).distance, lessThan(0.01));
      await tap(find.byTooltip('Reset type flag size'));
      expect(tester.getSize(swords), const Size.square(96));
      await tap(find.text('enemy-default'));
      expect(skull, findsOneWidget);
      expect(swords, findsNothing);
      await tap(
        find.descendant(
          of: find.byType(GridView),
          matching: find.text(initial.details.title),
        ),
      );
      expect(skull, findsNothing);
      await tap(find.text('weapons-default'));
      expect(swords, findsOneWidget);
      expect(tester.widget<LayeredCard>(card).entity, isNull);
      await tap(find.text('enemy-default'));
      expect(swords, findsNothing);
      expect(skull, findsNothing);
    });

    testWidgets('Overlay options and independent fonts at $width', (
      tester,
    ) async {
      await tester.openCardBuilder(width);
      final tap = tester.tapVisible;

      Future<void> choose(String label) => tap(
        find
            .descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.text(label),
            )
            .last,
      );
      final preview = tester.widget<LayeredCard>(find.byType(LayeredCard));
      expect(preview.overlays, unorderedEquals(CardOverlay.values));
      expect(preview.fonts[CardOverlay.power], 'mostly-fatal');
      expect(preview.sizes[CardOverlay.power], 110);
      final monster = monsterDetails[preview.entity]!;
      expect(
        find.descendant(
          of: find.byType(LayeredCard),
          matching: find.text(monster.title),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(LayeredCard),
          matching: find.text('${monster.power}'),
        ),
        findsOneWidget,
      );
      await choose('Monsters');
      await choose('Assets');
      await choose(monster.title);
      await choose('Assets');
      await choose('Overlays');
      await choose('Type flag');
      expect(find.byType(Slider), findsNothing);
      expect(find.text('Skull'), findsNothing);
      await choose('Type flag');
      await choose('Assets');
      await choose('Giant Bat');
      await choose('Assets');
      await choose('Type flag');
      expect(find.bySemanticsLabel('Monster'), findsOneWidget);
      final skull = find.bySemanticsLabel('Monster');
      final control = find.byKey(const ValueKey('size-type'));
      final centre = tester.getCenter(skull);
      expect(tester.getSize(skull), const Size.square(96));
      await tap(control);
      final iconSize = tester.widget<Slider>(control).value;
      expect(iconSize, isNot(96));
      expect(tester.getSize(skull), Size.square(iconSize));
      expect((tester.getCenter(skull) - centre).distance, lessThan(0.01));
      await tap(find.byTooltip('Reset type flag size'));
      expect(tester.getSize(skull), const Size.square(96));
      await choose('Skull');
      expect(find.bySemanticsLabel('Monster'), findsNothing);
      await choose('Skull');
      await choose('Type flag');
      expect(find.bySemanticsLabel('Monster'), findsOneWidget);
      expect(fontsFor(CardOverlay.power), same(fontsFor(CardOverlay.title)));
      expect(
        titleFonts.keys,
        orderedEquals([
          'mostly-fatal',
          'Skranji',
          'Grenze',
          'Rakkas',
          'Eczar',
          'Tagesschrift',
          'Spicy Rice',
          'Fraunces',
          'Fruktur',
          'Caprasimo',
          'BioRhyme',
          'Marhey',
          'Mirza',
          'Aref Ruqaa',
          'El Messiri',
          'Kufam',
        ]),
      );
      expect(
        flavourFonts.keys.toSet().intersection(titleFonts.keys.toSet()),
        isEmpty,
      );
      final sizes = {...defaultCardSizes};
      for (final entry in {
        CardOverlay.title: 'Kufam',
        CardOverlay.flavour: 'EB Garamond',
        CardOverlay.power: 'mostly-fatal',
      }.entries) {
        await choose(entry.key.label);
        final slider = find.byKey(ValueKey('size-${entry.key.name}'));
        expect(
          tester.widget<Slider>(slider).value,
          defaultCardSizes[entry.key],
        );
        await tap(slider);
        final changed = tester.widget<Slider>(slider).value;
        expect(changed, isNot(defaultCardSizes[entry.key]));
        sizes[entry.key] = changed;
        expect(
          tester.widget<LayeredCard>(find.byType(LayeredCard)).sizes,
          sizes,
        );
        Finder option(String name) =>
            find.byKey(ValueKey('${entry.key.name}-$name'));
        expect(
          fontsFor(entry.key),
          hasLength(switch (entry.key) {
            CardOverlay.title => 16,
            CardOverlay.flavour => 10,
            _ => 16,
          }),
        );
        for (final name in fontsFor(entry.key).keys) {
          expect(option(name), findsOneWidget);
        }
        await tap(option(entry.value));
        await choose(entry.key.label);
        expect(option(entry.value), findsNothing);
      }
      await choose('Overlays');
      TextStyle cardStyle(String value) => tester
          .widget<Text>(
            find.descendant(
              of: find.byType(LayeredCard),
              matching: find.text(value),
            ),
          )
          .style!;
      expect(cardStyle('Giant Bat').fontFamily, 'Kufam');
      expect(
        cardStyle('Essentially a mouse with air superiority.').fontFamily,
        'EB Garamond',
      );
      expect(cardStyle('3').fontFamily, 'mostly-fatal');
      for (final entry in sizes.entries) {
        if (entry.key == CardOverlay.type) continue;
        final value = switch (entry.key) {
          CardOverlay.title => 'Giant Bat',
          CardOverlay.flavour => 'Essentially a mouse with air superiority.',
          CardOverlay.power => '3',
          _ => throw StateError('No type size'),
        };
        expect(cardStyle(value).fontSize, entry.value);
      }
      await choose('Overlays');
      await choose('Title');
      await tap(find.byTooltip('Reset title size'));
      sizes[CardOverlay.title] = defaultCardSizes[CardOverlay.title]!;
      expect(tester.widget<LayeredCard>(find.byType(LayeredCard)).sizes, sizes);
      await choose('Overlays');
      await choose('Assets');
      await choose('Giant Bat');
      expect(find.bySemanticsLabel('Monster'), findsNothing);
    });
  }
}
