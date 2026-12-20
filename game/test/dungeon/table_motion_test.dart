import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mostly_fatal/game/dungeon/board_actions.dart';
import 'package:mostly_fatal/game/dungeon/board_layout.dart';
import 'package:mostly_fatal/game/dungeon/card_motion.dart';
import 'package:mostly_fatal/game/dungeon/run.dart';

import 'fixtures.dart';

void main() {
  final placement = Placement(71);
  BoardLayout layout(DungeonRun run) => BoardLayout(
    const Size(390, 844),
    run,
    placement,
    const EdgeInsets.only(top: 56, bottom: 34),
  );

  test(
    'Flee stays under HP and clear of the room, including the last pair',
    () {
      final first = DungeonRun.start(winningDeal());
      var last = first;
      for (var i = 0; i < 42; i++) {
        last = last.play(nextMove(last));
      }
      expect(last.isFinalRoom, isTrue);
      for (final (size, safe) in const [
        (Size(272, 236), EdgeInsets.zero),
        (Size(320, 568), EdgeInsets.zero),
        (Size(402, 874), EdgeInsets.only(top: 62, bottom: 34)),
        (Size(568, 280), EdgeInsets.zero),
        (Size(844, 390), EdgeInsets.fromLTRB(47, 0, 47, 21)),
        (Size(764, 934), EdgeInsets.zero),
        (Size(820, 1180), EdgeInsets.zero),
        (Size(1280, 800), EdgeInsets.zero),
      ]) {
        for (var seed = 0; seed < 20; seed++) {
          final deal = Placement(seed);
          final initial = BoardLayout(size, first, deal, safe);
          final finalPair = BoardLayout(size, last, deal, safe);
          expect(initial.deck.centre, finalPair.deck.centre);
          expect(initial.deck.width, finalPair.deck.width);
          expect(initial.flee, finalPair.flee);
          expect(initial.flee.top, greaterThanOrEqualTo(initial.header.bottom));
          expect(
            initial.flee.center.dx,
            closeTo(initial.header.left + initial.healthWidth / 2, .01),
          );
          expect(initial.flee.shortestSide, greaterThanOrEqualTo(48));
          for (final board in [initial, finalPair]) {
            for (final pose in board.poses.values) {
              final diagonal = pose.rotate(
                Offset(pose.width / 2, pose.height / 2),
              );
              final other = pose.rotate(
                Offset(-pose.width / 2, pose.height / 2),
              );
              final bounds =
                  Rect.fromPoints(
                    pose.centre + diagonal,
                    pose.centre - diagonal,
                  ).expandToInclude(
                    Rect.fromPoints(pose.centre + other, pose.centre - other),
                  );
              expect(
                bounds.overlaps(board.flee),
                isFalse,
                reason: '$size, seed $seed',
              );
            }
          }
          if (size == const Size(764, 934)) {
            expect(
              initial.poses[Spot.first]!.rect.top,
              lessThan(initial.flee.bottom),
            );
          }
        }
      }
    },
  );

  test('the tilt stays put across rebuilds and equipping a weapon', () {
    final run = DungeonRun.start(firstRoom());
    final first = layout(run);
    final equipped = layout(run.play(Move.equip(card('Longsword'))));
    expect(first.deck.angle, inExclusiveRange(-.22, -.14));
    expect(equipped.deck.angle, first.deck.angle);
    expect(equipped.deck.centre, first.deck.centre);
    expect(first.deck.turn, 1);
    expect(first.header.top, greaterThanOrEqualTo(56));
    expect(first.poses.values.map((pose) => pose.angle).toSet(), hasLength(4));
    for (final entry in first.poses.entries) {
      final pose = entry.value;
      expect(pose.angle.abs(), inExclusiveRange(0, .08));
      expect(pose.rect.top, greaterThan(first.header.bottom));
      expect(pose.rect.bottom, lessThan(first.bottom.top));
      expect(first.at(pose.centre), entry.key);
      if (entry.key != Spot.second) {
        expect(equipped.poses[entry.key]!.centre, pose.centre);
        expect(equipped.poses[entry.key]!.angle, pose.angle);
      }
    }
    final weapon = equipped.poses[Spot.weapon]!;
    expect(weapon.angle.abs(), inExclusiveRange(.04, .10));
    expect((844 - weapon.rect.top) / weapon.height, closeTo(.70, .001));
    for (final x in [0.0, weapon.centre.dx, 389.9]) {
      expect(equipped.at(Offset(x, weapon.centre.dy)), Spot.bottom);
    }
    final sameRoom = layout(run);
    expect(sameRoom.poses[Spot.first]!.angle, first.poses[Spot.first]!.angle);
    final differentDeal = BoardLayout(
      first.size,
      run,
      Placement(72),
      first.safe,
    );
    expect(differentDeal.deck.angle, isNot(first.deck.angle));
    expect(
      differentDeal.poses[Spot.first]!.angle,
      isNot(first.poses[Spot.first]!.angle),
    );
  });

  test('the full-size pile bleeds off both edges and clears the hand', () {
    final run = DungeonRun.start(firstRoom())
        .play(Move.equip(card('Longsword')));
    for (final (size, safe) in [
      (const Size(320, 568), EdgeInsets.zero),
      (const Size(390, 844), EdgeInsets.zero),
      (const Size(402, 874), const EdgeInsets.only(top: 62, bottom: 34)),
      (const Size(430, 932), EdgeInsets.zero),
      (const Size(764, 934), EdgeInsets.zero),
      (const Size(844, 390), const EdgeInsets.fromLTRB(47, 0, 47, 21)),
      (const Size(820, 1180), EdgeInsets.zero),
      (const Size(1280, 800), EdgeInsets.zero),
    ]) {
      for (var seed = 0; seed < 40; seed++) {
        final table = BoardLayout(size, run, Placement(seed), safe);
        final weapon = table.poses[Spot.weapon]!;
        final card = table.poses[Spot.first]!;
        final corner = Offset(0, size.height);
        final base = table.deck;
        final top = table.deckTop(44);
        if (size == const Size(764, 934)) {
          // The upper rim and right edge should both be visible further
          // into the room, while both cards still cover the screen corner.
          expect(
            top.contains(corner + Offset(card.width * .5, -card.width * 1.04)),
            isTrue,
          );
          expect(base.contains(corner + Offset(card.width * .9, 0)), isTrue);
        }
        for (final pose in [base, top]) {
          expect(pose.width, card.width);
          expect(pose.contains(corner), isTrue, reason: '$size, seed $seed');
          final tip =
              pose.centre +
              pose.rotate(Offset(pose.width / 2, -pose.height / 2));
          expect(tip.dx, greaterThan(0));
          expect(tip.dy, greaterThan(table.status.bottom));
          expect(table.at(tip), Spot.bottom);
        }
        // The deck leans towards the corner. Its rightmost visible point
        // is at the bottom, where it must still clear the weapon.
        final right = base.centre + base.rotate(Offset(base.width / 2, 0));
        final axis = base.rotate(const Offset(0, 1));
        final edge = right.dx + (size.height - right.dy) * axis.dx / axis.dy;
        expect(weapon.contains(Offset(edge, size.height)), isFalse);
        expect(table.limit.width, greaterThan(0));
        expect(table.limit.right, lessThanOrEqualTo(size.width - safe.right));
      }
    }
  });

  test('every draw lowers the top by one layer down to a single card', () {
    final table = layout(DungeonRun.start(firstRoom()));
    final base = table.deck;
    expect(table.deckTop(1), same(base));
    for (var count = 2; count <= 44; count++) {
      final top = table.deckTop(count);
      final next = table.deckTop(count - 1);
      expect(next.centre.dx, greaterThan(top.centre.dx));
      expect(next.centre.dy, greaterThan(top.centre.dy));
      expect(top.angle, base.angle);
      expect(
        (next.centre - top.centre).distance,
        closeTo((base.centre - top.centre).distance / (count - 1), .001),
      );
    }
  });

  test('each opening card lifts and flips from the deck in sequence', () {
    final table = layout(DungeonRun.start(firstRoom()));
    final opening = TableMotion.opening(table);
    expect(opening.flights, hasLength(4));
    expect(opening.deckCount(0), 44);
    expect(opening.deckCount(opening.duration.toDouble()), 40);
    var previous = -1;
    for (final flight in opening.flights) {
      expect(flight.start, greaterThan(previous));
      previous = flight.start;
      final top = table.deckTop(opening.deckCount(flight.start.toDouble()));
      expect(flight.from.centre, top.centre);
      expect(flight.from.angle, top.angle);
      expect(flight.from.width, flight.to.width);
      expect(flight.at(.4).lift, greaterThan(0));
      expect(flight.at(.4).turn, inExclusiveRange(0, 1));
      expect(flight.at(1), same(table.poses[flight.lands]));
      expect(flight.at(1).turn, 0);
      expect(flight.at(1).angle, isNot(0));
    }
  });

  for (final nearEnd in [false, true]) {
    test(
      'flee tucks the room under the deck before any new deal, near end = $nearEnd',
      () {
        var run = DungeonRun.start(nearEnd ? winningDeal() : firstRoom());
        if (nearEnd) {
          for (var i = 0; i < 39; i++) {
            run = run.play(nextMove(run));
          }
          expect(run.draw, hasLength(1));
        }
        final before = layout(run);
        const flee = Move.flee();
        final after = layout(run.play(flee));
        final motion = TableMotion.play(before, after, flee);
        final tuck = motion.flights.where((f) => f.kind == FlightKind.tuck);
        final deal = motion.flights.where((f) => f.kind == FlightKind.deal);
        expect(tuck.map((f) => f.card), run.cards);
        expect(deal.map((f) => f.card), [...run.draw, ...run.cards].take(4));
        expect(motion.deckCount(0), run.draw.length);
        expect(motion.deckCount(tuck.last.end.toDouble()), run.draw.length + 4);
        expect(motion.deckCount(motion.duration.toDouble()), run.draw.length);
        expect(deal.first.start, greaterThan(tuck.last.end));
        for (final flight in tuck) {
          expect(flight.at(0).turn, 0);
          final lip = flight.at(.68);
          expect(lip.turn, 1);
          expect(lip.angle, closeTo(before.deck.angle, .0001));
          expect(lip.rect.left, greaterThan(before.deck.rect.right));
          expect(flight.at(.90).rect.overlaps(before.deck.rect), isTrue);
          expect(flight.at(1), same(before.deck));
        }
        for (final flight in deal) {
          final count = motion.deckCount(flight.start.toDouble());
          expect(flight.from.centre, after.deckTop(count).centre);
          expect(flight.from.angle, before.deck.angle);
        }
        if (nearEnd) {
          expect(after.run.draw.single, run.cards.last);
          expect(
            after.poses[Spot.weapon]!.angle,
            before.poses[Spot.weapon]!.angle,
          );
        }
      },
    );
  }

  test('the carry stays face up and the last draw leaves an empty deck', () {
    var run = DungeonRun.start(winningDeal());
    for (var i = 0; i < 41; i++) {
      run = run.play(nextMove(run));
    }
    final move = nextMove(run);
    final after = layout(run.play(move));
    expect(after.run.isFinalRoom, isTrue);
    final motion = TableMotion.play(
      layout(run),
      after,
      move,
      source: Spot.values[run.slots.indexOf(move.target)],
    );
    final carry = motion.flights.singleWhere((f) => f.kind == FlightKind.carry);
    expect(carry.card, run.cards.last);
    expect(carry.at(.5).turn, 0);
    expect(carry.to, same(after.poses[Spot.first]));
    final last = motion.flights.singleWhere((f) => f.kind == FlightKind.deal);
    expect(last.card, run.draw.single);
    expect(last.from.centre, layout(run).deck.centre);
    expect(last.from.width, layout(run).deck.width);
    expect(motion.deckCount(0), 1);
    expect(motion.deckCount(motion.duration.toDouble()), 0);
  });
}
