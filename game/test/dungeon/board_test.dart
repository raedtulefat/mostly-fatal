import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/game/dungeon/board.dart';
import 'package:mostly_fatal/game/dungeon/board_actions.dart';
import 'package:mostly_fatal/game/dungeon/board_widgets.dart';
import 'package:mostly_fatal/game/dungeon/card_stock.dart';
import 'package:mostly_fatal/game/dungeon/deck.dart';
import 'package:mostly_fatal/game/dungeon/run.dart';
import 'package:mostly_fatal/game/dungeon/table_flights.dart';
import 'package:mostly_fatal/game/dungeon/session.dart';
import 'package:mostly_fatal/menus/card_layers.dart' show LayeredCard;

import 'fixtures.dart';

Finder keyed(String name) => find.byKey(ValueKey(name));
Finder slot(Spot s) => keyed('spot-${s.name}');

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
  testWidgets(
    'the first deal waits for launch and the whole pile precedes a fresh deal',
    (tester) async {
      final gate = Completer<void>();
      final session = await mount(
        tester,
        const Size(390, 844),
        launchComplete: gate.future,
      );
      expectPile(tester, 44);
      expect(keyed('flight-deal-Ogre'), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      expectPile(tester, 44);
      gate.complete();
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 125));
      expectPile(tester, 42);
      expect(keyed('flight-deal-Ogre'), findsOneWidget);
      await tester.tap(keyed('flee'));
      expect(session.moves, isEmpty);
      await tester.pumpAndSettle();
      expectPile(tester, 40);
      await tester.tap(keyed('flee'));
      await tester.pump();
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
    const point = Offset(32, 769);
    final stock = tester.widget<CardStock>(keyed('draw-pile'));
    expect(stock.pose.contains(point), isTrue);
    await tester.tapAt(point);
    await tester.pumpAndSettle();
    expect(game.moves, isEmpty);
    expect(keyed('inspected-card'), findsNothing);
    for (final source in [Spot.second, Spot.first, Spot.fourth]) {
      final start = tester.getCenter(slot(source));
      await tester.dragFrom(start, point - start);
      await tester.pumpAndSettle();
    }
    expect(game.run!.weapon, card('Longsword'));
    expect(game.run!.lastKill, isNull);
    expect(game.run!.hp, 14);
    expect(game.run!.number, 2);
    expectPile(tester, 37);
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
      final session = await mount(
        tester,
        const Size(430, 932),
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
      final held = await lift(tester, Spot.second, Spot.first);
      await tester.tap(slot(Spot.third));
      await tester.tap(keyed('flee'), warnIfMissed: false);
      await tester.pump();
      expect(session.run, same(before));
      await held.cancel();
      await tester.pumpAndSettle();
      expect(session.run, same(before));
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

  testWidgets('the white menu and trail boots have separate tap targets', (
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
    final prints = keyed('flee-prints');
    final flee = keyed('flee');
    expect(tester.getSize(flee), const Size(76, 68));
    expect(tester.getSize(prints), const Size(68, 39));
    expect(tester.getCenter(prints).dx, tester.getCenter(find.text('Flee')).dx);
    expect(tester.widget<Text>(find.text('Flee')).style!.fontSize, 22);
    final style = tester.widget<TextButton>(flee).style!;
    for (final states in [
      <WidgetState>{},
      {WidgetState.disabled},
    ]) {
      expect(style.backgroundColor!.resolve(states), Colors.transparent);
      expect(style.side?.resolve(states), isNull);
    }
    expect(
      tester.getRect(prints).top,
      greaterThan(tester.getRect(header).bottom),
    );
    expect(
      tester.getRect(prints).bottom,
      lessThan(tester.getRect(find.text('Flee')).top),
    );
    await tester.tap(prints);
    await tester.pumpAndSettle();
    expect(session.run!.flees, 1);
    await tester.tap(find.text('Flee'), warnIfMissed: false);
    await tester.pump();
    expect(find.textContaining('You fled the last room.'), findsOneWidget);
    expect(session.run!.flees, 1);
  });

  testWidgets('the gap between the boots and Flee works on a short board', (
    tester,
  ) async {
    final session = await mount(tester, const Size(844, 390), reduced: true);
    final target = tester.getRect(keyed('flee'));
    expect(target.size, const Size(64, 56));
    final boots = tester.getRect(keyed('flee-prints'));
    final label = tester.getRect(find.text('Flee'));
    expect(boots.bottom, lessThan(label.top));
    await tester.tapAt(
      Offset(target.center.dx, (boots.bottom + label.top) / 2),
    );
    await tester.pumpAndSettle();
    expect(session.run!.flees, 1);
    expect(tester.getRect(keyed('flee')), target);
    await tester.tapAt(label.center);
    await tester.pump();
    expect(find.textContaining('You fled the last room.'), findsOneWidget);
    expect(session.run!.flees, 1);
  });

  testWidgets('flee moves all cards, disabled twice in a row and mid-room', (
    tester,
  ) async {
    final session = await mount(tester, const Size(360, 640));
    await tester.tap(keyed('flee'));
    await tester.pumpAndSettle();
    expect(session.run!.flees, 1);
    final state = session.run;
    await tester.tap(keyed('flee'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(session.run, same(state));
    await drag(tester, Spot.first, Spot.bottom);
    await tester.tap(keyed('flee'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(session.run!.played, 1);
    expect(session.run!.flees, 1);
  });

  testWidgets('defeat, scoring and replay on a small landscape screen', (
    tester,
  ) async {
    final session = await mount(
      tester,
      const Size(568, 280),
      deck: () => withOpening(['Ancient Dragon', 'Ogre']),
    );
    await drag(tester, Spot.first, Spot.bottom);
    expect(session.run!.hp, 6);
    await drag(tester, Spot.second, Spot.bottom);
    expect(find.text('Defeat'), findsOneWidget);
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
      final session = await mount(
        tester,
        const Size(393, 852),
        deck: winningDeal,
        reduced: !bonus,
      );
      final visited = <DungeonCard>{};
      for (int i = 0; i < 44; i++) {
        final run = session.run!;
        expect(run.finished, isFalse, reason: 'stopped at $i');
        expect(run.resolved, i);
        expectPile(tester, run.draw.length);
        final source = Spot
            .values[!bonus && i == 42 ? 1 : run.slots.indexOf(run.cards.first)];
        final c = source.card(run)!;
        visited.add(c);
        expect(
          find.descendant(of: slot(source), matching: find.byType(LayeredCard)),
          findsOneWidget,
        );
        if (i == 42) {
          expect(find.text('Last room'), findsOneWidget);
          expect(run.draw, isEmpty);
          expect(find.text('0/2 played'), findsOneWidget);
          await tester.tap(keyed('flee'), warnIfMissed: false);
          await tester.pump();
          expect(session.run, same(run));
        }
        switch (c.kind) {
          case Encounter.weapon:
            await drag(tester, source, Spot.bottom);
          case Encounter.monster:
            await drag(tester, Spot.weapon, source);
          case Encounter.health:
            await drag(tester, source, Spot.bottom);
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
