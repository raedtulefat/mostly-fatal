import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/game/dungeon/board.dart';
import 'package:mostly_fatal/game/dungeon/board_actions.dart';
import 'package:mostly_fatal/game/dungeon/board_widgets.dart';
import 'package:mostly_fatal/game/dungeon/card_sounds.dart';
import 'package:mostly_fatal/game/dungeon/card_stock.dart';
import 'package:mostly_fatal/game/dungeon/deck.dart';
import 'package:mostly_fatal/game/dungeon/flee_chip.dart';
import 'package:mostly_fatal/game/dungeon/flee_sheet.dart';
import 'package:mostly_fatal/game/dungeon/run.dart';
import 'package:mostly_fatal/game/dungeon/table_flights.dart';
import 'package:mostly_fatal/game/dungeon/session.dart';
import 'package:mostly_fatal/menus/card_layers.dart' show LayeredCard;

import 'fixtures.dart';

Finder keyed(String name) => find.byKey(ValueKey(name));

class _SoundLog extends CardSounds {
  final played = <Map<String, int>>[];
  bool active = false;

  List<String> get handling => [
    for (final batch in played)
      for (final cue in batch.entries)
        if (cue.key.startsWith('assets/audio/card_'))
          '${cue.key.split('_')[1]}@${cue.value}',
  ];

  @override
  void play(Map<String, int> sounds) {
    active = true;
    played.add(sounds);
  }

  @override
  void prepare() {}
  @override
  void stop() => active = false;
  @override
  void dispose() => stop();
}

Finder slot(Spot s) => keyed('spot-${s.name}');

ChipPose flyingPose(WidgetTester tester) =>
    tester.widget<FleeFlight>(find.byType(FleeFlight)).sample();

Offset flyingCentre(WidgetTester tester) =>
    tester.getTopLeft(keyed('flee-chip')) + flyingPose(tester).centre;

void expectNoFlee() {
  expect(keyed('flee'), findsNothing);
  expect(keyed('flee-chip'), findsNothing);
  expect(find.bySemanticsLabel('Flee'), findsNothing);
}

void expectPile(WidgetTester tester, int count) {
  final pile = find.byType(DrawPile);
  expect(find.descendant(of: pile, matching: find.byType(Text)), findsNothing);
  final label = count == 0
      ? 'Draw pile empty'
      : 'Draw pile, $count ${count == 1 ? "card" : "cards"} remaining';
  expect(find.bySemanticsLabel(label), findsOneWidget);
  if (count == 0) {
    expect(keyed('draw-pile'), findsNothing);
    return;
  }
  final stock = tester.widget<CardStock>(keyed('draw-pile'));
  expect(stock.stack, count);
  expect(stock.child, isA<PrintedBack>());
  expect(
    stock.pose.centre,
    tester.widget<DrawPile>(pile).layout.deckTop(count).centre,
  );
}

Future<DungeonSession> mount(
  WidgetTester tester,
  Size size, {
  List<DungeonCard> Function() deck = firstRoom,
  bool reduced = false,
  Future<void>? launchComplete,
  CardSounds? sounds,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await loadTableArt(tester, deck);
  final session = DungeonSession(deal: deck, persist: false)..start();
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(size: size, disableAnimations: reduced),
          child: DungeonBoard(
            session: session,
            sounds: sounds,
            launchComplete: launchComplete,
            onMenu: () {},
            onRestart: session.start,
            onLeave: () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return session;
}

Future<TestGesture> lift(
  WidgetTester tester,
  Spot from,
  Spot to, {
  PointerDeviceKind kind = PointerDeviceKind.touch,
}) async {
  final a = tester.getCenter(slot(from));
  final b = tester.getCenter(slot(to));
  final gesture = await tester.startGesture(a, kind: kind);
  await tester.pump();
  await gesture.moveTo(Offset.lerp(a, b, .45)!);
  await tester.pump(const Duration(milliseconds: 40));
  await gesture.moveTo(b);
  await tester.pump(const Duration(milliseconds: 50));
  return gesture;
}

Future<void> drag(
  WidgetTester tester,
  Spot from,
  Spot to, {
  PointerDeviceKind kind = PointerDeviceKind.touch,
}) async {
  await (await lift(tester, from, to, kind: kind)).up();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('leaving the app cancels the deal without replaying it', (
    tester,
  ) async {
    final log = _SoundLog();
    final gate = Completer<void>();
    await mount(
      tester,
      const Size(390, 844),
      sounds: log,
      launchComplete: gate.future,
    );
    gate.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(log.active, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(log.active, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(log.played, hasLength(1));
    await drag(tester, Spot.second, Spot.first);
    expect(log.handling, ['pickup@0', 'contact@0']);
    await drag(tester, Spot.weapon, Spot.third);
    expect(log.handling, ['pickup@0', 'contact@0', 'pickup@0', 'contact@0']);
    expect(log.played.last.values, [539, 687, 835]);
    expect(log.played, hasLength(6));
    await drag(tester, Spot.weapon, Spot.second);
    expect(log.handling.skip(4), ['pickup@0', 'reject@0', 'table@215']);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(log.active, isFalse);
  });

  for (final reduced in [false, true]) {
    testWidgets('only a released invalid target rejects, reduced=$reduced', (
      tester,
    ) async {
      final log = _SoundLog();
      final session = await mount(
        tester,
        const Size(390, 844),
        sounds: log,
        reduced: reduced,
      );
      final start = tester.getCenter(slot(Spot.first));
      final held = await tester.startGesture(start);
      await held.moveBy(const Offset(3, 2));
      expect(log.handling, isEmpty);
      await held.moveTo(tester.getCenter(slot(Spot.second)));
      await held.moveTo(tester.getCenter(slot(Spot.fourth)));
      await held.moveTo(start);
      expect(log.handling, ['pickup@0']);
      await held.up();
      await tester.pumpAndSettle();
      final landing = reduced ? 'table@0' : 'table@215';
      expect(log.handling, ['pickup@0', landing]);
      log.played.clear();

      final room = tester.widget<DrawPile>(find.byType(DrawPile)).layout;
      final empty = room.header.bottomCenter;
      expect(room.at(empty), isNull);
      await tester.dragFrom(start, empty - start);
      await tester.pumpAndSettle();
      expect(log.handling, ['pickup@0', landing]);
      log.played.clear();

      await drag(tester, Spot.second, Spot.fourth);
      expect(log.handling, [
        'pickup@0',
        'reject@0',
        reduced ? 'table@120' : 'table@215',
      ]);
      log.played.clear();
      final cancelled = await lift(tester, Spot.first, Spot.second);
      await tester.tap(slot(Spot.third));
      await cancelled.cancel();
      await tester.pumpAndSettle();
      expect(log.handling, ['pickup@0']);
      expect(session.moves, isEmpty);
    });
  }

  testWidgets('equipping, bare hands and healing all land on the table', (
    tester,
  ) async {
    final log = _SoundLog();
    final session = await mount(tester, const Size(390, 844), sounds: log);
    await drag(tester, Spot.second, Spot.bottom);
    await drag(tester, Spot.first, Spot.weapon);
    await drag(tester, Spot.fourth, Spot.bottom);
    expect(session.moves.map((m) => m.kind), [
      MoveKind.equip,
      MoveKind.barehanded,
      MoveKind.heal,
    ]);
    expect(log.handling, [
      for (var i = 0; i < 3; i++) ...['pickup@0', 'table@0'],
    ]);
    expect(log.played.last.values, [539, 687, 835]);
  });

  testWidgets('inspection lifts once, then either returns or takes', (
    tester,
  ) async {
    final log = _SoundLog();
    await mount(tester, const Size(390, 844), sounds: log);
    for (final delta in [const Offset(-110, 0), const Offset(0, 145)]) {
      log.played.clear();
      await tester.tap(slot(Spot.second));
      await tester.pumpAndSettle();
      expect(log.handling, ['pickup@0']);
      await tester.drag(keyed('inspected-card'), delta);
      await tester.pumpAndSettle();
      expect(log.handling, [
        'pickup@0',
        delta.dy > 0 ? 'table@0' : 'table@315',
      ]);
    }
  });

  testWidgets(
    'the first deal waits for launch and the whole pile precedes a fresh deal',
    (tester) async {
      final gate = Completer<void>();
      final log = _SoundLog();
      final session = await mount(
        tester,
        const Size(390, 844),
        launchComplete: gate.future,
        sounds: log,
      );
      expectPile(tester, 44);
      expectNoFlee();
      expect(keyed('flight-deal-Ogre'), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      expect(log.played, isEmpty);
      expectPile(tester, 44);
      gate.complete();
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 125));
      expect(log.played.single.values, [229, 377, 525, 673]);
      expectPile(tester, 43);
      expect(keyed('flight-deal-Ogre'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 25));
      expectPile(tester, 42);
      expect(keyed('flight-deal-Longsword'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 950));
      expect(find.byType(TableFlights), findsOneWidget);
      expectNoFlee();
      expect(session.moves, isEmpty);
      await tester.pumpAndSettle();
      expectPile(tester, 40);
      final initial = session.run;
      final chip = keyed('flee-chip');
      final start = tester.getCenter(chip);
      final diameter = tester.getSize(chip).width;
      final layout = tester.widget<DrawPile>(find.byType(DrawPile)).layout;
      await tester.tap(keyed('flee'));
      await tester.pump();
      expect(log.played.last, {
        'assets/audio/red_clay_release.wav': 0,
        'assets/audio/red_clay_landing.wav': 520,
      });
      expect(keyed('flee'), findsNothing);
      expect(find.bySemanticsLabel('Flee'), findsNothing);
      expect(flyingCentre(tester), start);
      await tester.pump(const Duration(milliseconds: FleeToss.flight ~/ 2));
      final peak = flyingCentre(tester);
      expect(peak.dy, lessThan(start.dy - diameter * 1.5));
      expect(peak.dy, lessThan(layout.room.center.dy));
      expect(peak.dx, greaterThan(start.dx));
      expect(find.byType(TableFlights), findsNothing);
      expectPile(tester, 40);
      await tester.tapAt(start);
      await tester.tap(slot(Spot.first));
      await tester.pump(
        const Duration(milliseconds: FleeToss.flight ~/ 2 + FleeToss.rebound),
      );
      final landed = flyingCentre(tester);
      expect(
        (landed - layout.room.center).distance,
        lessThan(layout.deck.width * .25),
      );
      expect(landed.dy, greaterThan(peak.dy));
      expect(keyed('inspected-card'), findsNothing);
      await tester.pump(const Duration(milliseconds: FleeMotion.pause - 1));
      expect(log.played, hasLength(2));
      expect(flyingCentre(tester), landed);
      expect(session.run, same(initial));
      expect(session.moves, isEmpty);
      expect(find.byType(TableFlights), findsNothing);
      // The controller completes on the first frame past its duration.
      await tester.pump(const Duration(milliseconds: 16));
      expect(session.moves.single.kind, MoveKind.flee);
      expect(log.played, hasLength(3));
      expect(log.played.last.values, [
        273,
        366,
        459,
        552,
        1018,
        1166,
        1314,
        1462,
      ]);
      expectNoFlee();
      await tester.pump(const Duration(milliseconds: 400));
      expect(keyed('flight-tuck-Ogre'), findsOneWidget);
      expect(keyed('flight-deal-Orc'), findsNothing);
      final stack = tester.widget<Stack>(
        find.descendant(
          of: find.byType(TableFlights),
          matching: find.byWidgetPredicate(
            (w) =>
                w is Stack &&
                w.children.any(
                  (c) => c.key == const ValueKey('flight-tuck-Ogre'),
                ),
          ),
        ),
      );
      expect(
        stack.children.indexWhere(
          (w) => w.key == const ValueKey('flight-tuck-Ogre'),
        ),
        lessThan(stack.children.indexWhere((w) => w is DrawPile)),
      );
      await tester.pump(const Duration(milliseconds: 360));
      expectPile(tester, 44);
      expect(keyed('flight-deal-Orc'), findsNothing);
      await tester.pump(const Duration(milliseconds: 50));
      expect(keyed('flight-deal-Orc'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byType(TableFlights), findsNothing);
      expectPile(tester, 40);
      expectNoFlee();
      expect(session.run!.flees, 1);
    },
  );

  testWidgets(
    'reduced motion, keyboard attacks and down to play do not need a drag',
    (tester) async {
      final gate = Completer<void>();
      final session = await mount(
        tester,
        const Size(375, 812),
        reduced: true,
        launchComplete: gate.future,
      );
      expect(find.byType(TableFlights), findsNothing);
      expectPile(tester, 40);
      gate.complete();
      Future<void> key(Spot spot, LogicalKeyboardKey key) async {
        await tester.tap(slot(spot));
        await tester.pump();
        expect(keyed('inspected-card'), findsOneWidget);
        await tester.sendKeyEvent(key);
        await tester.pump();
        expect(keyed('inspected-card'), findsNothing);
        expect(find.byType(TableFlights), findsNothing);
      }

      await key(Spot.second, LogicalKeyboardKey.digit1);
      expect(session.run!.hp, 18);
      expect(session.run!.played, 2);
      await key(Spot.weapon, LogicalKeyboardKey.digit3);
      expect(session.run!.lastKill, card('Skeleton'));
      await key(Spot.first, LogicalKeyboardKey.arrowDown);
      expect(session.run!.hp, 20);
      expect(session.run!.healUsed, isTrue);
    },
  );

  testWidgets(
    'all 44 inspections fill the card without the printed back or buttons',
    (tester) async {
      for (final card in DungeonCard.deck) {
        final run = DungeonRun.start(withOpening([card.name]));
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: SizedBox(
                width: 160,
                height: 240,
                child: CardDetailsBack(run: run, spot: Spot.first),
              ),
            ),
          ),
        );
        expect(find.text(card.name), findsOneWidget);
        expect(find.text(card.details.flavour), findsOneWidget);
        expect(find.byType(PrintedBack), findsNothing);
        final details = find.byType(CardDetailsBack);
        final surface = find
            .descendant(of: details, matching: find.byType(DecoratedBox))
            .first;
        expect(tester.getTopLeft(surface), tester.getTopLeft(details));
        expect(tester.getBottomRight(surface), tester.getBottomRight(details));
        expect(find.byType(ButtonStyleButton), findsNothing);
        expect(tester.takeException(), isNull, reason: card.name);
      }
    },
  );
  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(844, 390),
    const Size(1280, 800),
  ]) {
    testWidgets('rulebook opening with two drags, then a second fight $size', (
      tester,
    ) async {
      final session = await mount(tester, size);
      expect(find.byType(LayeredCard), findsNWidgets(4));
      final gesture = await lift(
        tester,
        Spot.second,
        Spot.first,
        kind: size.width > 1000
            ? PointerDeviceKind.mouse
            : PointerDeviceKind.touch,
      );
      expect(find.text('Ogre · 2 damage · 2 moves'), findsOneWidget);
      expect(session.run!.played, 0);
      expect(session.run!.hp, 20);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(session.run!.hp, 18);
      expect(session.run!.weapon, card('Longsword'));
      expect(find.text('2/3 played'), findsOneWidget);
      expect(find.text('Up to 7'), findsOneWidget);
      expect(slot(Spot.first), findsNothing);
      expect(slot(Spot.second), findsNothing);
      expect(slot(Spot.weapon), findsOneWidget);
      await drag(tester, Spot.weapon, Spot.third);
      expect(session.run!.number, 2);
      expect(session.run!.lastKill, card('Skeleton'));
      expect(session.run!.cards.first, card('Apple'));
      expect(session.run!.hp, 18);
      expect(find.text('Up to 3'), findsOneWidget);
      expectPile(tester, 37);
      final before = session.run;
      await drag(tester, Spot.weapon, Spot.second);
      expect(session.run, same(before));
      expect(find.textContaining('below power 4'), findsOneWidget);
      await drag(tester, Spot.first, Spot.bottom);
      expect(session.run!.hp, 20);
      await drag(tester, Spot.second, Spot.bottom);
      expect(session.run!.hp, 13);
      await drag(tester, Spot.third, Spot.bottom);
      expect(session.run!.number, 3);
      expect(session.run!.hp, 13);
      expect(session.run!.cards.first, card('Hydra'));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'the hand bleeds off-screen and the full width accepts any room card',
    (tester) async {
      final game = await mount(tester, const Size(402, 759));
      expect(find.text('Bare hands'), findsNothing);
      expect(find.text('Equip here'), findsNothing);
      expect(tester.getCenter(keyed('hp')).dy, lessThan(70));
      final drop = tester.getRect(slot(Spot.bottom));
      expect(drop.width, 402);
      expect(drop.bottom, 759);
      await drag(tester, Spot.second, Spot.first);
      final weapon = tester.getRect(slot(Spot.weapon));
      expect((759 - weapon.top) / weapon.height, closeTo(.70, .035));
      expect(find.text('Up to 7'), findsOneWidget);
      final held = await lift(tester, Spot.third, Spot.weapon);
      expect(find.text('Bare hands · 4 damage · 1 move'), findsOneWidget);
      await held.up();
      await tester.pumpAndSettle();
      expect(game.run!.hp, 14);
      expect(game.run!.lastKill, card('Ogre'));
      expect(game.run!.weapon, card('Longsword'));
      expect(game.run!.cards.first, card('Apple'));
      expect(
        (tester.getCenter(slot(Spot.weapon)) - weapon.center).distance,
        lessThan(.001),
      );
    },
  );

  testWidgets('the visible draw pile stays part of the bottom drop area', (
    tester,
  ) async {
    final game = await mount(tester, const Size(390, 844));
    final point = tester.getCenter(keyed('flee'));
    final stock = tester.widget<CardStock>(keyed('draw-pile'));
    expect(stock.pose.contains(point), isTrue);
    for (final source in [Spot.second, Spot.first, Spot.fourth]) {
      final start = tester.getCenter(slot(source));
      await tester.dragFrom(start, point - start);
      await tester.pumpAndSettle();
      expect(game.run!.flees, 0);
    }
    expect(game.run!.weapon, card('Longsword'));
    expect(game.run!.lastKill, isNull);
    expect(game.run!.hp, 14);
    expect(game.run!.number, 2);
    expectPile(tester, 37);
    expect(keyed('flee'), findsOneWidget);
  });

  testWidgets(
    'a quick follow-up can interrupt the slash but cannot replay the first hit',
    (tester) async {
      final session = await mount(tester, const Size(375, 812));
      final gesture = await lift(tester, Spot.second, Spot.first);
      await gesture.up();
      await tester.pump();
      expect(session.run!.hp, 18);
      final attack = await lift(tester, Spot.weapon, Spot.third);
      await attack.up();
      await tester.pumpAndSettle();
      expect(session.run!.number, 2);
      expect(session.run!.lastKill, card('Skeleton'));
      expect(session.run!.hp, 18);
      expect(session.moves, hasLength(2));
    },
  );

  testWidgets(
    'drag down, armed attack, blocked combo, replacement, then attack',
    (tester) async {
      final log = _SoundLog();
      final session = await mount(
        tester,
        const Size(430, 932),
        sounds: log,
        deck: () =>
            withOpening(['Longsword', 'Ogre', 'Dagger', 'Skeleton', 'Rat']),
      );
      await drag(tester, Spot.first, Spot.bottom);
      expect(session.run!.played, 1);
      expect(session.run!.weapon, card('Longsword'));
      await drag(tester, Spot.weapon, Spot.second);
      expect(session.run!.played, 2);
      expect(session.run!.lastKill, card('Ogre'));
      final old = session.run;
      await drag(tester, Spot.third, Spot.fourth);
      expect(session.run, same(old));
      expect(log.handling.skip(4), ['pickup@0', 'reject@0', 'table@215']);
      expect(find.textContaining('need two moves'), findsOneWidget);
      await drag(tester, Spot.third, Spot.bottom);
      expect(session.run!.weapon, card('Dagger'));
      expect(session.run!.lastKill, isNull);
      await drag(tester, Spot.weapon, Spot.first);
      expect(session.run!.hp, 16);
    },
  );

  testWidgets(
    'invalid drops, extra fingers, cancellation and rotation are safe',
    (tester) async {
      final session = await mount(tester, const Size(390, 844));
      final before = session.run;
      await drag(tester, Spot.first, Spot.second);
      expect(session.run, same(before));
      final flee = tester.getCenter(keyed('flee'));
      final held = await lift(tester, Spot.second, Spot.first);
      await tester.tap(slot(Spot.third));
      expectNoFlee();
      await tester.tapAt(flee);
      await tester.pump();
      expect(session.run, same(before));
      await held.cancel();
      await tester.pumpAndSettle();
      expect(session.run, same(before));
      expect(keyed('flee'), findsOneWidget);
      final dragOff = await lift(tester, Spot.second, Spot.first);
      await dragOff.moveTo(const Offset(-20, 300));
      await dragOff.up();
      await tester.pumpAndSettle();
      expect(session.run, same(before));
      final rotate = await lift(tester, Spot.second, Spot.first);
      tester.view.physicalSize = const Size(844, 390);
      await tester.pump();
      await rotate.up();
      await tester.pumpAndSettle();
      expect(session.run, same(before));
      expect(find.byType(Dialog), findsNothing);
    },
  );

  testWidgets('flip to read details, then swipe back without playing', (
    tester,
  ) async {
    final session = await mount(tester, const Size(320, 568));
    expect(find.bySemanticsLabel('Longsword, weapon, power 6'), findsOneWidget);
    final start = tester.getCenter(slot(Spot.second));
    for (final delta in [
      const Offset(-110, 0),
      const Offset(111, 2),
      const Offset(0, -120),
      const Offset(100, 60),
    ]) {
      await tester.tap(slot(Spot.second));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 240));
      expect(find.byType(CardDetailsBack), findsOneWidget);
      expectNoFlee();
      // During a flip only the pile still shows the ornamental print.
      expect(find.byType(PrintedBack), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('Longsword'), findsWidgets);
      expect(find.textContaining('Blocks up to 6'), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNothing);
      await tester.drag(keyed('inspected-card'), delta);
      await tester.pumpAndSettle();
      expect(keyed('inspected-card'), findsNothing);
      expect(keyed('flee'), findsOneWidget);
      expect(session.moves, isEmpty);
      expect(tester.getCenter(slot(Spot.second)), start);
    }
  });

  testWidgets('swipe down on details equips, fights barehanded and heals', (
    tester,
  ) async {
    final session = await mount(tester, const Size(390, 844));
    Future<void> swipe(Spot spot) async {
      await tester.tap(slot(spot));
      await tester.pumpAndSettle();
      await tester.drag(keyed('inspected-card'), const Offset(0, 145));
      await tester.pumpAndSettle();
      expect(keyed('inspected-card'), findsNothing);
    }

    await swipe(Spot.second);
    expect(session.run!.weapon, card('Longsword'));
    await swipe(Spot.weapon);
    expect(session.run!.played, 1);
    await swipe(Spot.first);
    expect(session.run!.hp, 12);
    expect(session.run!.lastKill, isNull);
    await swipe(Spot.fourth);
    expect(session.run!.hp, 14);
    expect(session.run!.number, 2);
    expect(session.run!.cards.first, card('Skeleton'));
    expect(session.moves, hasLength(3));
  });

  testWidgets(
    'one painter shows both solid edges and the reverse without rebuilding',
    (tester) async {
      final game = await mount(tester, const Size(390, 844));
      final chip = keyed('flee-chip');
      final faces = tester.widgetList<CardFace>(find.byType(CardFace)).toList();
      const quarter = Duration(milliseconds: FleeToss.flight ~/ 4);
      await tester.tap(keyed('flee'));
      await tester.pump();
      final original = tester.widget<CustomPaint>(chip);
      expect(
        find.descendant(
          of: find.byType(FleeFlight),
          matching: find.byType(RepaintBoundary),
        ),
        findsOneWidget,
      );
      for (final back in [true, false]) {
        await tester.pump(quarter);
        expect(
          chip,
          paints
            ..drawImageRect(source: FleeSheet.contact)
            ..drawImageRect(source: FleeSheet.diffuse)
            ..drawImageRect(source: FleeSheet.wall, image: FleeSheet.image),
        );
        expect(flyingCentre(tester).isFinite, isTrue);
        await tester.pump(quarter);
        expect(
          chip,
          paints
            ..drawImageRect(
              source: back ? FleeSheet.diffuse : FleeSheet.contact,
            )
            ..drawImageRect(
              source: back ? FleeSheet.back : FleeSheet.front,
              image: FleeSheet.image,
            ),
        );
        expect(tester.widget<CustomPaint>(chip), same(original));
        expect(tester.widgetList<CardFace>(find.byType(CardFace)), faces);
        expect(game.moves, isEmpty);
      }
      await tester.pumpAndSettle();
      expect(game.moves.single.kind, MoveKind.flee);
    },
  );

  testWidgets('the menu stays in the header and the chip sits on the pile', (
    tester,
  ) async {
    final session = await mount(tester, const Size(764, 934));
    final header = find.byType(BoardHeader);
    final menu = keyed('game-menu');
    final icon = tester.widget<Icon>(
      find.descendant(of: menu, matching: find.byIcon(Icons.menu)),
    );
    expect(icon.color, Colors.white);
    expect(tester.getRect(menu).shortestSide, greaterThanOrEqualTo(48));
    expect(tester.getRect(menu).right, tester.getRect(header).right);
    expect(tester.getCenter(find.text('Room 1')).dx, closeTo(382, .01));
    final heart = tester.widget<Image>(
      find.descendant(of: header, matching: find.byType(Image)),
    );
    expect((heart.image as AssetImage).assetName, heartFlagAsset);
    final chip = keyed('flee-chip');
    final flee = keyed('flee');
    final stock = tester.widget<CardStock>(keyed('draw-pile'));
    final centre = tester.getCenter(flee);
    expect(stock.pose.contains(centre), isTrue);
    expect(find.bySemanticsLabel('Flee'), findsOneWidget);
    expect(find.descendant(of: header, matching: flee), findsNothing);
    final target = tester.getSize(flee);
    expect(target.width, closeTo(target.height, .01));
    expect(target.width, inInclusiveRange(94, 108));
    expect((tester.getCenter(chip) - centre).distance, lessThan(.001));
    expect(FleeSheet.image, isNotNull);
    expect(
      chip,
      paints
        ..drawImageRect(source: FleeSheet.contact)
        ..drawImageRect(source: FleeSheet.front, image: FleeSheet.image),
    );
    await tester.tapAt(Offset(tester.getCenter(keyed('hp')).dx, 90));
    await tester.pumpAndSettle();
    expect(session.moves, isEmpty);
    await tester.tapAt(centre - Offset(0, target.height * .28));
    await tester.pumpAndSettle();
    expect(session.run!.flees, 1);
    expectNoFlee();
    await tester.tapAt(centre);
    await tester.pump();
    expect(find.textContaining('You fled the last room.'), findsNothing);
    expect(session.run!.flees, 1);
  });

  testWidgets('tapping the chip label skips the toss with reduced motion', (
    tester,
  ) async {
    final log = _SoundLog();
    final session = await mount(
      tester,
      const Size(844, 390),
      reduced: true,
      sounds: log,
    );
    final target = tester.getRect(keyed('flee'));
    expect(target.shortestSide, greaterThanOrEqualTo(48));
    final label = target.center + Offset(0, target.height * .16);
    await tester.tapAt(label);
    await tester.pump();
    expect(session.run!.flees, 1);
    expect(log.played.last, {
      'assets/audio/red_clay_landing.wav': 0,
      'assets/audio/old_parchment_1.wav': 120,
      'assets/audio/dealer_flick_1.wav': 240,
    });
    expect(find.byType(FleeFlight), findsNothing);
    expect(find.byType(TableFlights), findsNothing);
    expectNoFlee();
    await tester.tapAt(label);
    await tester.pump();
    expect(find.textContaining('You fled the last room.'), findsNothing);
    expect(session.run!.flees, 1);
    expect(log.played, hasLength(2));
  });

  testWidgets(
    'the toss lands between the cards after rotation and commits once',
    (tester) async {
      final session = await mount(tester, const Size(390, 844));
      await tester.tap(keyed('flee'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      tester.view.physicalSize = const Size(844, 390);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(session.moves, isEmpty);
      final layout = tester.widget<DrawPile>(find.byType(DrawPile)).layout;
      final chip = flyingCentre(tester);
      expect(
        (chip - layout.room.center).distance,
        lessThan(layout.deck.width * .25),
      );
      await tester.pumpAndSettle();
      expect(session.moves.single.kind, MoveKind.flee);
      expectNoFlee();
    },
  );

  for (final (reach, flightMs) in [(0.2, 300), (0.6, 455), (1.0, 610)]) {
    testWidgets('Red clay lands at $flightMs ms after the flick is released', (
      tester,
    ) async {
      final log = _SoundLog();
      final game = await mount(tester, const Size(390, 844), sounds: log);
      final layout = tester.widget<DrawPile>(find.byType(DrawPile)).layout;
      final start = tester.getCenter(keyed('flee'));
      final pointer = await tester.startGesture(start);
      await pointer.moveTo(Offset.lerp(start, layout.room.center, reach)!);
      await tester.pump(const Duration(milliseconds: 360));
      expect(log.played, hasLength(1));
      await pointer.up();
      await tester.pump();
      expect(log.played.last, {
        'assets/audio/red_clay_release.wav': 0,
        'assets/audio/red_clay_landing.wav': flightMs,
      });
      await tester.pump(Duration(milliseconds: flightMs));
      expect(flyingPose(tester).height, closeTo(0, .001));
      expect(game.moves, isEmpty);
      expect(log.played, hasLength(2));
      await tester.pumpAndSettle();
      expect(game.moves.single.kind, MoveKind.flee);
      expect(log.played, hasLength(3));
      expect(log.played.last.keys.first, 'assets/audio/old_parchment_1.wav');
    });
  }

  for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
    testWidgets('a $kind flick carries past release without a high bounce', (
      tester,
    ) async {
      final game = await mount(tester, const Size(390, 844));
      final start = tester.getCenter(keyed('flee'));
      final chip = keyed('flee-chip');
      final diameter = tester.getSize(chip).width;
      final grip = start + const Offset(7, 8);
      final pointer = await tester.startGesture(grip, kind: kind);
      await pointer.moveBy(
        const Offset(27, -36),
        timeStamp: const Duration(milliseconds: 30),
      );
      await tester.pump();
      await pointer.moveBy(
        const Offset(27, -36),
        timeStamp: const Duration(milliseconds: 60),
      );
      await tester.pump();
      final release = start + const Offset(54, -72);
      final held = flyingCentre(tester);
      expect(held.dx, closeTo(release.dx, .01));
      expect(
        held.dy,
        inInclusiveRange(release.dy - diameter * .12, release.dy),
      );
      expect(find.byType(FleeFlight), findsOneWidget);
      expect(keyed('flee'), findsNothing);
      expect(game.moves, isEmpty);
      await pointer.up(timeStamp: const Duration(milliseconds: 63));
      await tester.pump();
      expect((flyingCentre(tester) - held).distance, lessThan(.01));
      await tester.pump(const Duration(milliseconds: 32));
      final early = flyingCentre(tester);
      expect(early.dx, greaterThan(release.dx + 8));
      expect(early.dy, lessThan(held.dy));
      expect(flyingPose(tester).height, greaterThan(diameter * .25));
      expect(flyingPose(tester).axis, closeTo(math.atan2(3, 4), .02));
      await tester.tapAt(start);
      await tester.tap(slot(Spot.fourth));
      await tester.pump(Duration(milliseconds: FleeFlick.flightFor(1) - 32));
      expect(flyingPose(tester).flip, closeTo(2 * math.pi, .00001));
      final impact = flyingCentre(tester);
      expect(impact.dx, greaterThan(early.dx));
      await tester.pump(const Duration(milliseconds: FleeFlick.settle));
      final resting = flyingCentre(tester);
      expect(resting.dx, greaterThan(impact.dx));
      expect(resting.dy, lessThan(early.dy));
      expect(
        (resting - release).direction,
        closeTo(const Offset(3, -4).direction, .02),
      );
      expect(keyed('inspected-card'), findsNothing);
      expect(game.moves, isEmpty);
      expectPile(tester, 40);
      await tester.pumpAndSettle();
      expect(game.moves.single.kind, MoveKind.flee);
      expect(game.run!.cards.first, card('Orc'));
      expectNoFlee();
    });
  }

  testWidgets('a curved flick turns with the last part of the swipe', (
    tester,
  ) async {
    final game = await mount(tester, const Size(390, 844));
    final start = tester.getCenter(keyed('flee'));
    final p = await tester.startGesture(start);
    await p.moveBy(
      const Offset(0, -200),
      timeStamp: const Duration(milliseconds: 140),
    );
    await p.moveBy(
      const Offset(130, 0),
      timeStamp: const Duration(milliseconds: 240),
    );
    await tester.pump();
    final held = flyingCentre(tester);
    await p.up(timeStamp: const Duration(milliseconds: 243));
    await tester.pump();
    expect((flyingCentre(tester) - held).distance, lessThan(.01));
    await tester.pump(const Duration(milliseconds: 120));
    final airborne = flyingPose(tester);
    expect(airborne.axis, closeTo(math.pi / 2, .08));
    expect(airborne.ground.dx, greaterThan(held.dx));
    expect(airborne.centre.dy, lessThan(held.dy - 30));
    expect(airborne.drift, greaterThan(0));
    expect(game.moves, isEmpty);
    await tester.pumpAndSettle();
    expect(game.moves.single.kind, MoveKind.flee);
  });

  testWidgets('a medium flick shows two turns without rebuilding the cards', (
    tester,
  ) async {
    final game = await mount(tester, const Size(764, 934));
    final faces = tester.widgetList<CardFace>(find.byType(CardFace)).toList();
    expect(faces, hasLength(4));
    final layout = tester.widget<DrawPile>(find.byType(DrawPile)).layout;
    final start = tester.getCenter(keyed('flee'));
    final p = await tester.startGesture(start);
    await p.moveTo(
      Offset.lerp(start, layout.room.center, .6)!,
      timeStamp: const Duration(milliseconds: 135),
    );
    await tester.pump();
    expect(flyingPose(tester).flip, 0);
    expect(tester.widgetList<CardFace>(find.byType(CardFace)), faces);
    await p.up(timeStamp: const Duration(milliseconds: 140));
    await tester.pump();
    final halfTurn = Duration(microseconds: FleeFlick.flightFor(2) * 1000 ~/ 4);
    for (final back in [true, false, true, false]) {
      await tester.pump(halfTurn);
      expect(flyingPose(tester).reverse, back);
      expect(tester.widgetList<CardFace>(find.byType(CardFace)), faces);
      expect(game.moves, isEmpty);
      expect(find.byType(TableFlights), findsNothing);
    }
    expect(flyingPose(tester).flip, closeTo(4 * math.pi, .00001));
    await tester.pumpAndSettle();
    expect(game.moves.single.kind, MoveKind.flee);
  });

  testWidgets('dragging over a card and pausing drops the chip right there', (
    tester,
  ) async {
    final game = await mount(tester, const Size(390, 844));
    final target = tester.getCenter(slot(Spot.second));
    final pointer = await tester.startGesture(tester.getCenter(keyed('flee')));
    await pointer.moveTo(target, timeStamp: const Duration(milliseconds: 120));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(slot(Spot.first));
    expect(game.moves, isEmpty);
    expect(keyed('inspected-card'), findsNothing);
    await pointer.up(timeStamp: const Duration(milliseconds: 420));
    await tester.pump();
    await tester.pump(
      Duration(milliseconds: FleeFlick.flightFor(3) + FleeFlick.settle),
    );
    expect(flyingPose(tester).flip, closeTo(6 * math.pi, .00001));
    expect((flyingCentre(tester) - target).distance, lessThan(.01));
    await tester.pump(const Duration(milliseconds: FleeMotion.pause - 1));
    expect((flyingCentre(tester) - target).distance, lessThan(.01));
    expect(game.moves, isEmpty);
    await tester.pumpAndSettle();
    expect(game.moves.single.kind, MoveKind.flee);
    expect(game.run!.weapon, isNull);
  });

  testWidgets(
    'cancelling a chip drag restores the button without spending a move',
    (tester) async {
      final log = _SoundLog();
      final game = await mount(tester, const Size(390, 844), sounds: log);
      final start = tester.getCenter(keyed('flee'));
      for (final keyboard in [false, true]) {
        final pointer = await tester.startGesture(start);
        await pointer.moveTo(tester.getCenter(slot(Spot.first)));
        await tester.pump();
        expect(find.byType(FleeFlight), findsOneWidget);
        if (keyboard) {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pump();
          await pointer.up();
        } else {
          await pointer.cancel();
        }
        await tester.pumpAndSettle();
        expect(game.moves, isEmpty);
        expect(log.played, hasLength(1));
        expect(tester.getCenter(keyed('flee')), start);
        expect(find.byType(FleeFlight), findsNothing);
      }
      await tester.tap(keyed('flee'));
      await tester.pumpAndSettle();
      expect(game.moves.single.kind, MoveKind.flee);
    },
  );

  testWidgets(
    'Escape cancels a press before it moves, then a small wobble still taps',
    (tester) async {
      final game = await mount(tester, const Size(390, 844));
      final start = tester.getCenter(keyed('flee'));
      final cancelled = await tester.startGesture(
        start,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await cancelled.up();
      await tester.pumpAndSettle();
      expect(game.moves, isEmpty);

      final tap = await tester.startGesture(
        start,
        kind: PointerDeviceKind.mouse,
      );
      await tap.moveBy(const Offset(4, -3));
      await tap.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 335));
      expect(flyingCentre(tester).dy, lessThan(330));
      expect(game.moves, isEmpty);
      await tester.pumpAndSettle();
      expect(game.moves.single.kind, MoveKind.flee);
    },
  );

  testWidgets('keyboard focus can still toss the chip once', (tester) async {
    final game = await mount(tester, const Size(390, 844));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.byType(FleeFlight), findsOneWidget);
    expect(game.moves, isEmpty);
    await tester.pumpAndSettle();
    expect(game.moves.single.kind, MoveKind.flee);
  });

  testWidgets('reduced motion keeps dragging but skips the slide and pause', (
    tester,
  ) async {
    final game = await mount(tester, const Size(667, 375), reduced: true);
    final pointer = await tester.startGesture(tester.getCenter(keyed('flee')));
    await pointer.moveBy(const Offset(100, -30));
    await tester.pump();
    expect(game.moves, isEmpty);
    await pointer.up();
    await tester.pump();
    expect(game.moves.single.kind, MoveKind.flee);
    expect(find.byType(FleeFlight), findsNothing);
    expect(find.byType(TableFlights), findsNothing);
    expectNoFlee();
  });

  testWidgets('a pending throw cannot affect a new run', (tester) async {
    final session = await mount(tester, const Size(390, 844));
    await tester.tap(keyed('flee'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(FleeFlight), findsOneWidget);
    session.start();
    await tester.pumpAndSettle();
    expect(session.moves, isEmpty);
    expect(session.run!.flees, 0);
    expect(keyed('flee'), findsOneWidget);
  });

  testWidgets('Flee disappears after a play and after fleeing for one room', (
    tester,
  ) async {
    final session = await mount(tester, const Size(360, 640));
    final first = tester.getCenter(keyed('flee'));
    await drag(tester, Spot.second, Spot.bottom);
    expectNoFlee();
    await tester.tapAt(first);
    await tester.pumpAndSettle();
    expect(session.run!.played, 1);
    expect(session.run!.flees, 0);
    await drag(tester, Spot.weapon, Spot.first);
    await drag(tester, Spot.weapon, Spot.third);
    expect(session.run!.number, 2);
    final target = tester.getCenter(keyed('flee'));
    tester.semantics.tap(find.semantics.byLabel('Flee'));
    await tester.pumpAndSettle();
    expect(session.run!.flees, 1);
    expectNoFlee();
    final state = session.run;
    await tester.tapAt(target);
    await tester.pumpAndSettle();
    expect(session.run, same(state));
    for (final source in [Spot.first, Spot.second, Spot.third]) {
      expectNoFlee();
      await drag(tester, source, Spot.bottom);
    }
    expect(session.run!.number, 3);
    expect(keyed('flee'), findsOneWidget);
    expect(session.run!.flees, 1);
  });

  testWidgets('defeat, scoring and replay on a small landscape screen', (
    tester,
  ) async {
    final log = _SoundLog();
    final session = await mount(
      tester,
      const Size(568, 280),
      sounds: log,
      deck: () => withOpening(['Ancient Dragon', 'Ogre']),
    );
    await drag(tester, Spot.first, Spot.bottom);
    expect(session.run!.hp, 6);
    await drag(tester, Spot.second, Spot.bottom);
    expect(find.text('Defeat'), findsOneWidget);
    expect(log.handling, ['pickup@0', 'table@0', 'pickup@0', 'table@0']);
    expect(log.active, isTrue);
    expect(find.text('Score -188'), findsOneWidget);
    expect(find.byType(LayeredCard), findsNothing);
    await tester.ensureVisible(keyed('play-again'));
    await tester.tap(keyed('play-again'));
    await tester.pumpAndSettle();
    expect(session.run!.number, 1);
    expect(session.run!.hp, 20);
    expect(session.run!.finished, isFalse);
  });

  for (final bonus in [true, false]) {
    testWidgets('play an entire 44-card run by dragging, bonus=$bonus', (
      tester,
    ) async {
      final log = _SoundLog();
      final session = await mount(
        tester,
        const Size(393, 852),
        deck: winningDeal,
        reduced: !bonus,
        sounds: log,
      );
      final visited = <DungeonCard>{};
      for (int i = 0; i < 44; i++) {
        final run = session.run!;
        expect(run.finished, isFalse, reason: 'stopped at $i');
        expect(run.resolved, i);
        expectPile(tester, run.draw.length);
        if (run.played == 0 && !run.isFinalRoom) {
          expect(keyed('flee'), findsOneWidget);
          final stock = tester.widget<CardStock>(keyed('draw-pile'));
          expect(stock.pose.contains(tester.getCenter(keyed('flee'))), isTrue);
        } else {
          expectNoFlee();
        }
        final source = Spot
            .values[!bonus && i == 42 ? 1 : run.slots.indexOf(run.cards.first)];
        final c = source.card(run)!;
        log.played.clear();
        visited.add(c);
        expect(
          find.descendant(of: slot(source), matching: find.byType(LayeredCard)),
          findsOneWidget,
        );
        if (i == 42) {
          expect(find.text('Last room'), findsOneWidget);
          expect(run.draw, isEmpty);
          expect(find.text('0/2 played'), findsOneWidget);
        }
        switch (c.kind) {
          case Encounter.weapon:
            await drag(tester, source, Spot.bottom);
          case Encounter.monster:
            await drag(tester, Spot.weapon, source);
          case Encounter.health:
            await drag(tester, source, Spot.bottom);
        }
        expect(log.handling, [
          'pickup@0',
          c.kind == Encounter.monster ? 'contact@0' : 'table@0',
        ]);
        if (!bonus && session.run!.draw.length < run.draw.length) {
          expect(log.played.last.values, [120]);
        }
      }
      expect(visited, hasLength(44));
      expect(find.text(bonus ? 'Bonus victory' : 'Victory'), findsOneWidget);
      expect(find.text(bonus ? 'Score 30' : 'Score 20'), findsOneWidget);
      expect(session.run!.won, isTrue);
      expect(find.byType(LayeredCard), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
