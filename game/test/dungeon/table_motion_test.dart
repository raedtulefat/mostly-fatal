import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mostly_fatal/game/dungeon/board_actions.dart';
import 'package:mostly_fatal/game/dungeon/board_layout.dart';
import 'package:mostly_fatal/game/dungeon/card_motion.dart';
import 'package:mostly_fatal/game/dungeon/flee_chip.dart';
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
    'Flee follows the exposed top card without covering the room or hand',
    () {
      final first = DungeonRun.start(winningDeal());
      var last = first;
      for (var i = 0; i < 39; i++) {
        last = last.play(nextMove(last));
      }
      expect(last.draw, hasLength(1));
      expect(last.blocked(const Move.flee()), isNull);
      var pair = last;
      for (var i = 0; i < 3; i++) {
        pair = pair.play(nextMove(pair));
      }
      expect(pair.isFinalRoom, isTrue);
      for (final (size, safe) in const [
        (Size(272, 236), EdgeInsets.zero),
        (Size(320, 568), EdgeInsets.zero),
        (Size(402, 874), EdgeInsets.only(top: 62, bottom: 34)),
        (Size(568, 280), EdgeInsets.zero),
        (Size(812, 375), EdgeInsets.fromLTRB(44, 0, 44, 21)),
        (Size(844, 390), EdgeInsets.fromLTRB(47, 0, 47, 21)),
        (Size(932, 430), EdgeInsets.fromLTRB(59, 0, 59, 21)),
        (Size(764, 934), EdgeInsets.zero),
        (Size(820, 1180), EdgeInsets.zero),
        (Size(1280, 800), EdgeInsets.zero),
      ]) {
        for (var seed = 0; seed < 20; seed++) {
          final deal = Placement(seed);
          final initial = BoardLayout(size, first, deal, safe);
          final single = BoardLayout(size, last, deal, safe);
          final finalPair = BoardLayout(size, pair, deal, safe);
          expect(initial.deck.centre, finalPair.deck.centre);
          expect(initial.deck.width, finalPair.deck.width);
          expect(
            single.flee.center.dy,
            greaterThanOrEqualTo(initial.flee.center.dy),
          );
          for (final board in [initial, single]) {
            final target = board.flee;
            final card = board.deckTop(board.run.draw.length);
            expect(
              card.contains(target.center),
              isTrue,
              reason: '$size, seed $seed',
            );
            expect(target.shortestSide, greaterThanOrEqualTo(48));
            expect(target.height, closeTo(target.width, .001));
            final diameter = board.chipDiameter;
            final toss = FleeToss(board);
            final landing = toss
                .at(board, toss.duration.inMilliseconds.toDouble())
                .ground;
            // The centre of the four dealt cards excludes the pile, the hand
            // and the header in both the two-row and four-across layouts.
            final centre =
                [Spot.first, Spot.second, Spot.third, Spot.fourth]
                    .map((spot) => board.poses[spot]!.centre)
                    .reduce((a, b) => a + b) /
                4;
            expect((landing - centre).distance, lessThan(card.width * .28));
            expect(card.contains(landing), isFalse);
            for (var ms = 0; ms <= FleeToss.flight; ms += 26) {
              final pose = toss.at(board, ms.toDouble());
              expect(
                pose.ground.dy - pose.height - diameter * .5,
                greaterThanOrEqualTo(board.header.bottom),
              );
            }
            expect(landing.dx - diameter / 2, greaterThanOrEqualTo(safe.left));
            expect(
              landing.dy + diameter / 2,
              lessThanOrEqualTo(size.height - safe.bottom),
            );
            expect(target.left, greaterThanOrEqualTo(safe.left - .001));
            expect(
              target.bottom,
              lessThanOrEqualTo(size.height - safe.bottom + .001),
            );
            expect(target.top, greaterThanOrEqualTo(board.bottom.top));
            expect(target.overlaps(board.header), isFalse);
            expect(board.at(target.center), Spot.bottom);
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
        }
      }
    },
  );

  test(
    'taps arc above the room and settle in a new spot among the four cards',
    () {
      final room = DungeonRun.start(winningDeal());
      final board = layout(room);
      final toss = FleeToss(board);
      expect(toss.at(board, 0).ground, board.flee.center);
      final peak = toss.at(board, FleeToss.flight / 2);
      expect(peak.lift, 1);
      expect(peak.ground.dy - peak.height, lessThan(board.room.center.dy));
      expect(toss.at(board, FleeToss.flight.toDouble()).lift, 0);
      final hop = toss.at(board, FleeToss.flight + FleeToss.rebound / 2);
      expect(hop.lift, closeTo(.04, .001));
      final end = toss.at(board, toss.duration.inMilliseconds.toDouble());
      final rest = toss.at(
        board,
        (FleeToss.flight + FleeToss.rebound).toDouble(),
      );
      expect(rest.lift, 0);
      expect(rest.ground, end.ground);
      final direction = rest.ground - board.flee.center;
      expect(peak.axis, closeTo(math.atan2(direction.dx, -direction.dy), .001));
      expect(rest.angle, end.angle);
      expect(
        (rest.ground - board.room.center).distance,
        lessThan(board.deck.width * .25),
      );
      expect(FleeToss(layout(room)).scatter, toss.scatter);
      final next = room.play(const Move.flee());
      expect(FleeToss(layout(next)).scatter, isNot(toss.scatter));
    },
  );

  test('a tap makes one full coin flip before touching down face up', () {
    final board = layout(DungeonRun.start(firstRoom()));
    final toss = FleeToss(board);
    for (var step = 0; step <= 8; step++) {
      final pose = toss.at(board, FleeToss.flight * step / 8);
      expect(pose.flip, closeTo(step * math.pi / 4, .00001));
      expect(pose.reverse, step > 2 && step < 6);
      expect(pose.pitch.abs(), lessThanOrEqualTo(math.pi / 2));
      if (step == 2 || step == 6) {
        expect(pose.pitch.abs(), closeTo(math.pi / 2, .00001));
      }
    }
    for (final ms in [
      FleeToss.flight.toDouble(),
      FleeToss.flight + FleeToss.rebound / 2,
      toss.duration.inMilliseconds.toDouble(),
    ]) {
      final pose = toss.at(board, ms);
      expect(pose.flip, 2 * math.pi);
      expect(pose.reverse, isFalse);
      expect(pose.pitch.abs(), lessThan(.03));
    }
  });

  test(
    'flick distance sets one to three turns in a single arc on every board',
    () {
      final run = DungeonRun.start(firstRoom());
      for (final size in const [
        Size(272, 236),
        Size(390, 844),
        Size(844, 390),
        Size(764, 934),
        Size(1280, 800),
      ]) {
        final board = BoardLayout(size, run, placement, EdgeInsets.zero);
        for (final (reach, count) in const [
          (.12, 1),
          (.399, 1),
          (.401, 2),
          (.70, 2),
          (.799, 2),
          (.801, 3),
          (1.0, 3),
        ]) {
          final release = Offset.lerp(
            board.flee.center,
            board.room.center,
            reach,
          )!;
          final flick = FleeFlick(board, release, Offset.zero);
          expect(flick.turns, count);
          final flight = FleeFlick.flightFor(count);
          expect(flight / count, greaterThanOrEqualTo(200));
          expect(
            flick.duration.inMilliseconds,
            flight + FleeFlick.settle + FleeMotion.pause,
          );
          final apex = flick.at(board, flight / 2);
          expect(apex.height, greaterThan(board.chipDiameter * .4));
          expect(apex.scale, greaterThan(flick.at(board, 0).scale));
          final drag = release - board.flee.center;
          expect(apex.axis, closeTo(math.atan2(drag.dx, -drag.dy), .001));
          for (var step = 0; step <= 8 * count; step++) {
            final pose = flick.at(board, flight * step / (8 * count));
            expect((pose.ground - release).distance, lessThan(.001));
            expect(pose.height, inInclusiveRange(0, board.chipDiameter * .85));
            expect(pose.pitch.abs(), lessThanOrEqualTo(math.pi / 2 + .00001));
            expect(pose.flip, closeTo(step * math.pi / 4, .00001));
            if (step % 4 == 2) {
              expect(pose.pitch.abs(), closeTo(math.pi / 2, .00001));
            } else {
              expect(pose.reverse, step % 8 > 2 && step % 8 < 6);
            }
          }
          for (final ms in [
            flight,
            flight + FleeFlick.settle,
            flick.duration.inMilliseconds,
          ]) {
            final landed = flick.at(board, ms.toDouble());
            expect(landed.height, 0);
            expect(landed.pitch, closeTo(0, .00001));
            expect(landed.reverse, isFalse);
          }
        }
      }
    },
  );

  test('the leading edge and arc follow the direction of release', () {
    final board = layout(DungeonRun.start(firstRoom()));
    final from = board.room.center;
    final d = board.chipDiameter;
    for (var step = 0; step < 8; step++) {
      final heading = Offset.fromDirection(step * math.pi / 4);
      final flick = FleeFlick(board, from, heading * (d * 12));
      final flight = FleeFlick.flightFor(flick.turns);
      final start = flick.at(board, 0);
      final high = flick.at(board, flight / 2);
      final impact = flick.at(board, flight.toDouble());
      final forward = Offset(math.sin(high.axis), -math.cos(high.axis));
      expect((forward - heading).distance, lessThan(.001));
      expect(
        (start.centre - FleeFlick.held(board, from).centre).distance,
        lessThan(.001),
      );
      expect(start.angle, 0);
      expect(
        high.centre.dy,
        lessThan(math.min(start.centre.dy, impact.centre.dy) - d * .2),
      );
      expect(high.scale, greaterThan(start.scale));
      expect(impact.centre, impact.ground);
      expect(impact.scale, 1);
      final travel = impact.ground - from;
      expect((travel / travel.distance - heading).distance, lessThan(.001));
      // The shadow crosses the table at a steady speed until contact.
      expect((high.ground - (from + travel / 2)).distance, lessThan(.001));
    }
  });

  test(
    'a faster release rises higher and skids to rest on the leading rim',
    () {
      final board = layout(DungeonRun.start(firstRoom()));
      final from = board.room.center;
      final slow = FleeFlick(board, from, const Offset(200, -250));
      final fast = FleeFlick(board, from, const Offset(800, -1000));
      expect(fast.turns, slow.turns);
      expect(fast.duration, slow.duration);
      final flight = FleeFlick.flightFor(fast.turns).toDouble();
      expect(
        fast.at(board, flight / 2).height,
        greaterThan(slow.at(board, flight / 2).height),
      );
      final impact = fast.at(board, flight);
      final skim = fast.at(board, flight + FleeFlick.settle / 2);
      final stop = fast.at(board, flight + FleeFlick.settle);
      final rest = fast.at(board, fast.duration.inMilliseconds.toDouble());
      expect(
        (impact.ground - from).distance,
        greaterThan((slow.at(board, flight).ground - from).distance),
      );
      expect(
        (skim.ground - impact.ground).distance,
        greaterThan((stop.ground - skim.ground).distance),
      );
      expect((stop.ground - skim.ground).distance, greaterThan(0));
      expect(skim.lift, 0);
      expect(skim.pitch, inExclusiveRange(0, .12));
      expect(stop.pitch, closeTo(0, .00001));
      expect(stop.height, 0);
      expect(rest.ground, stop.ground);
      expect(rest.angle, stop.angle);
    },
  );

  test('even a fast outward throw leaves room for the rim and the header', () {
    final run = DungeonRun.start(firstRoom());
    for (final (size, safe) in const [
      (Size(272, 236), EdgeInsets.zero),
      (Size(390, 844), EdgeInsets.only(top: 56, bottom: 34)),
      (Size(844, 390), EdgeInsets.fromLTRB(47, 0, 47, 21)),
      (Size(764, 934), EdgeInsets.zero),
    ]) {
      final board = BoardLayout(size, run, placement, safe);
      final bounds = board.chipBounds;
      final table = Rect.fromLTRB(
        safe.left,
        board.header.bottom,
        size.width - safe.right,
        size.height - safe.bottom,
      );
      for (final from in [
        bounds.topLeft,
        bounds.topRight,
        bounds.center,
        bounds.bottomLeft,
        bounds.bottomRight,
      ]) {
        for (var step = 0; step < 8; step++) {
          final velocity = Offset.fromDirection(step * math.pi / 4, 15000);
          final flick = FleeFlick(board, from, velocity);
          final flight = FleeFlick.flightFor(flick.turns);
          expect(flick.at(board, flight / 2).scale, greaterThan(1.04));
          for (var ms = 0; ms <= flight + FleeFlick.settle; ms += 10) {
            final pose = flick.at(board, ms.toDouble());
            // The rim adds a little to the visible radius when tilted.
            final radius = board.chipDiameter * pose.scale * .505;
            expect(
              table.deflate(radius).contains(pose.centre),
              isTrue,
              reason:
                  '$size from $from at $ms ms toward $velocity, centre ${pose.centre}',
            );
          }
        }
      }
    }
  });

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
    expect(opening.flights.map((f) => f.start), [0, 148, 296, 444]);
    expect(opening.flights.map((f) => f.duration), everyElement(683));
    expect(opening.duration, 1127);
    expect(opening.deckCount(0), 44);
    expect(opening.deckCount(opening.duration.toDouble()), 40);
    for (final flight in opening.flights) {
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
        expect(tuck.last.end, 744);
        expect(deal.first.start, tuck.last.end + 45);
        expect(motion.duration - deal.first.start, 1127);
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
    expect(last.duration, 683);
    expect(last.from.centre, layout(run).deck.centre);
    expect(last.from.width, layout(run).deck.width);
    expect(motion.deckCount(0), 1);
    expect(motion.deckCount(motion.duration.toDouble()), 0);
  });
}
