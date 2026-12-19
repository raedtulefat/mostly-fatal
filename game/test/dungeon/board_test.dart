import 'dart:ui' show PointerDeviceKind;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/game/dungeon/board.dart';
import 'package:mostly_fatal/game/dungeon/board_actions.dart';
import 'package:mostly_fatal/game/dungeon/board_widgets.dart';
import 'package:mostly_fatal/game/dungeon/deck.dart';
import 'package:mostly_fatal/game/dungeon/session.dart';
import 'package:mostly_fatal/menus/card_layers.dart' show LayeredCard;

import 'fixtures.dart';

Finder keyed(String name) => find.byKey(ValueKey(name));
Finder slot(Spot s) => keyed('spot-${s.name}');

Future<DungeonSession> mount(
  WidgetTester tester,
  Size size, {
  List<DungeonCard> Function() deck = firstRoom,
  bool reduced = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final session = DungeonSession(deal: deck, persist: false)..start();
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(size: size, disableAnimations: reduced),
          child: DungeonBoard(
            session: session,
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
      expect(find.byType(EmptySlot), findsNWidgets(2));
      await drag(tester, Spot.weapon, Spot.third);
      expect(session.run!.number, 2);
      expect(session.run!.lastKill, card('Skeleton'));
      expect(session.run!.cards.first, card('Apple'));
      expect(session.run!.hp, 18);
      expect(find.text('Up to 3'), findsOneWidget);
      expect(find.text('37 in deck'), findsOneWidget);
      final before = session.run;
      await drag(tester, Spot.weapon, Spot.second);
      expect(session.run, same(before));
      expect(find.textContaining('below power 4'), findsOneWidget);
      await drag(tester, Spot.first, Spot.health);
      expect(session.run!.hp, 20);
      await drag(tester, Spot.second, Spot.hands);
      expect(session.run!.hp, 13);
      await drag(tester, Spot.third, Spot.health);
      expect(session.run!.number, 3);
      expect(session.run!.hp, 13);
      expect(session.run!.cards.first, card('Hydra'));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('wide phones keep the weapon value legible below its art', (
    tester,
  ) async {
    await mount(tester, const Size(402, 759));
    await drag(tester, Spot.second, Spot.first);
    final thumb = find.descendant(
      of: slot(Spot.weapon),
      matching: find.byType(CardFace),
    );
    final caption = find.text('Longsword · 6');
    expect(
      tester.getBottomLeft(thumb).dy,
      lessThan(tester.getTopLeft(caption).dy),
    );
    expect(
      tester.getBottomLeft(caption).dy,
      lessThan(tester.getBottomLeft(slot(Spot.weapon)).dy),
    );
    expect(find.text('Up to 7'), findsOneWidget);
    final moving = await lift(tester, Spot.third, Spot.hands);
    final preview = tester.getBottomLeft(keyed('move-feedback'));
    final dragImage = find.byType(CardFace).last;
    expect(tester.getTopLeft(dragImage).dy, greaterThanOrEqualTo(preview.dy));
    await moving.cancel();
    await tester.pumpAndSettle();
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

  testWidgets('drag to slot, reverse attack, replacement, then attack', (
    tester,
  ) async {
    final session = await mount(
      tester,
      const Size(430, 932),
      deck: () =>
          withOpening(['Longsword', 'Ogre', 'Dagger', 'Skeleton', 'Rat']),
    );
    await drag(tester, Spot.first, Spot.weapon);
    expect(session.run!.played, 1);
    expect(session.run!.weapon, card('Longsword'));
    await drag(tester, Spot.second, Spot.weapon);
    expect(session.run!.played, 2);
    expect(session.run!.lastKill, card('Ogre'));
    final old = session.run;
    await drag(tester, Spot.third, Spot.fourth);
    expect(session.run, same(old));
    expect(find.textContaining('need two moves'), findsOneWidget);
    await drag(tester, Spot.third, Spot.weapon);
    expect(session.run!.weapon, card('Dagger'));
    expect(session.run!.lastKill, isNull);
    await drag(tester, Spot.weapon, Spot.first);
    expect(session.run!.hp, 16);
  });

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

  testWidgets('tap to inspect, cancel or commit with accessible labels', (
    tester,
  ) async {
    final session = await mount(tester, const Size(320, 568));
    expect(find.bySemanticsLabel('Longsword, weapon, power 6'), findsOneWidget);
    await tester.tap(slot(Spot.second));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.textContaining('Equip and attack Ogre'), findsOneWidget);
    await tester.ensureVisible(keyed('close-inspection'));
    await tester.tap(keyed('close-inspection'));
    await tester.pumpAndSettle();
    expect(session.run!.played, 0);
    await tester.tap(slot(Spot.second));
    await tester.pumpAndSettle();
    final combo = keyed('action-equipAndAttack-Ogre');
    await tester.ensureVisible(combo);
    await tester.tap(combo);
    await tester.pumpAndSettle();
    expect(session.run!.played, 2);
    await tester.tap(slot(Spot.fourth));
    await tester.pumpAndSettle();
    await tester.tap(keyed('action-heal-Apple'));
    await tester.pumpAndSettle();
    expect(session.run!.hp, 20);
    expect(session.run!.number, 2);
    expect(session.run!.lastKill, card('Ogre'));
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
    await drag(tester, Spot.first, Spot.hands);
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
    await drag(tester, Spot.first, Spot.hands);
    expect(session.run!.hp, 6);
    await drag(tester, Spot.second, Spot.hands);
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
            await drag(tester, source, Spot.weapon);
          case Encounter.monster:
            await drag(tester, Spot.weapon, source);
          case Encounter.health:
            await drag(tester, source, Spot.health);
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
