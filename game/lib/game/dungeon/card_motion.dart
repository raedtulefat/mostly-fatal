import 'dart:math' as math;

import 'package:flutter/animation.dart';

import 'board_actions.dart';
import 'board_layout.dart';
import 'deck.dart';
import 'run.dart';

enum FlightKind { deal, tuck, carry, settle, discard, hit, inspect }

/// One timeline for the table. All positions are in board coordinates, so
/// a return can begin at the actual release point, even mid-flip.
class CardFlight {
  static const dealTurnEnd = .85;
  static const tuckPoint = .68;

  const CardFlight(
    this.card,
    this.from,
    this.to,
    this.kind, {
    this.start = 0,
    this.duration = 240,
    this.lands,
    this.detail,
  });

  final DungeonCard card;
  final CardPose from, to;
  final FlightKind kind;
  final int start, duration;
  final Spot? lands;
  final Spot? detail;
  int get end => start + duration;

  double progress(double ms) => ((ms - start) / duration).clamp(0.0, 1.0);

  CardPose at(double time) {
    final t = time.clamp(0.0, 1.0);
    if (t == 0) return from;
    if (t == 1) return to;
    switch (kind) {
      case FlightKind.tuck:
        // Turn face down clear of the stack, then slide UNDER its right edge.
        final lip = to.shifted(to.rotate(Offset(to.width * 1.12, 0)));
        if (t < tuckPoint) {
          return CardPose.between(
            from,
            lip,
            Curves.easeInOut.transform(t / tuckPoint),
            arch: from.width * .28,
            spin: .13,
            rise: .65,
          );
        }
        return CardPose.between(
          lip,
          to,
          Curves.easeInOut.transform((t - tuckPoint) / (1 - tuckPoint)),
        );
      case FlightKind.deal:
      case FlightKind.carry:
        final deal = kind == FlightKind.deal;
        final v = Curves.easeOutCubic.transform(t);
        final fly = CardPose.between(
          from,
          to,
          v,
          arch: to.width * (deal ? .34 : .16),
          spin: deal ? (lands!.index.isEven ? -.21 : .18) : .065,
        );
        return CardPose(
          fly.centre,
          fly.width,
          angle: fly.angle,
          lift: math.sin(math.pi * t) * .8,
          turn: deal
              ? 1 -
                    Curves.easeInOut.transform(
                      (t / dealTurnEnd).clamp(0.0, 1.0),
                    )
              : 0,
        );
      case FlightKind.hit:
        return CardPose.between(
          from,
          to,
          Curves.easeIn.transform(t),
          spin: -.055,
        );
      case FlightKind.discard:
        return CardPose.between(from, to, Curves.easeIn.transform(t));
      case FlightKind.inspect:
        return CardPose.between(
          from,
          to,
          Curves.easeInOutCubic.transform(t),
          rise: .28,
        );
      case FlightKind.settle:
        return CardPose.between(
          from,
          to,
          Curves.easeOutCubic.transform(t),
          arch: from.width * .08,
        );
    }
  }
}

class TableMotion {
  TableMotion(this.flights, this.finalCount);

  // Scale only the deal. At 1.0 each card flies for 410 ms, 89 ms apart.
  static const double dealSpeed = 0.60;
  static final int _dealIntervalMs = (89 / dealSpeed).round();
  static final int _dealDurationMs = (410 / dealSpeed).round();

  final List<CardFlight> flights;
  final int finalCount;
  late final int duration = flights.map((f) => f.end).reduce(math.max);
  late final bool dealing = flights.any((f) => f.kind == FlightKind.deal);
  late final Set<Spot> hidden = flights
      .map((f) => f.lands)
      .whereType<Spot>()
      .toSet();

  int deckCount(double ms) {
    var count = finalCount;
    for (final flight in flights) {
      if (flight.kind == FlightKind.deal && ms <= flight.start) count++;
      if (flight.kind == FlightKind.tuck && ms < flight.end) count--;
    }
    return count;
  }

  static List<CardFlight> _draw(BoardLayout layout, int first, int start) => [
    for (int i = first; i < layout.run.slots.length; i++)
      CardFlight(
        layout.run.slots[i]!,
        layout.deckTop(layout.run.draw.length + layout.run.slots.length - i),
        layout.poses[Spot.values[i]]!,
        FlightKind.deal,
        lands: Spot.values[i],
        start: start + (i - first) * _dealIntervalMs,
        duration: _dealDurationMs,
      ),
  ];

  factory TableMotion.opening(BoardLayout layout) =>
      TableMotion(_draw(layout, 0, 0), layout.run.draw.length);

  factory TableMotion.single(
    BoardLayout layout,
    Spot spot,
    CardPose from,
    CardPose to, {
    bool inspect = false,
  }) => TableMotion([
    CardFlight(
      spot.card(layout.run)!,
      from,
      to,
      inspect ? FlightKind.inspect : FlightKind.settle,
      detail: inspect ? spot : null,
      lands: spot,
      duration: inspect ? 315 : 215,
    ),
  ], layout.run.draw.length);

  factory TableMotion.play(
    BoardLayout old,
    BoardLayout next,
    Move move, {
    Spot? source,
    CardPose? release,
    bool inspected = false,
  }) {
    final before = old.run;
    final after = next.run;
    final flights = <CardFlight>[];
    if (move.kind == MoveKind.flee) {
      for (var i = 0; i < before.slots.length; i++) {
        flights.add(
          CardFlight(
            before.slots[i]!,
            old.poses[Spot.values[i]]!,
            old.deck,
            FlightKind.tuck,
            start: i * 93,
            duration: 465,
          ),
        );
      }
      flights.addAll(_draw(next, 0, flights.last.end + 45));
      return TableMotion(flights, after.draw.length);
    }
    CardPose offTable(CardPose pose) => CardPose(
      Offset(
        pose.centre.dx + pose.width * .14,
        old.size.height + pose.height * .6,
      ),
      pose.width,
      angle: pose.angle + .14,
    );

    final target = move.target!;
    final targetSpot = Spot.values[before.slots.indexOf(target)];
    final start = release ?? old.poses[source!]!;
    final details = inspected ? source : null;
    if (move.kind == MoveKind.attack || move.kind == MoveKind.equipAndAttack) {
      final monster = old.poses[targetSpot]!;
      flights.add(
        CardFlight(
          target,
          monster,
          monster.shifted(Offset(monster.width * .15, monster.width * .10)),
          FlightKind.hit,
          duration: 265,
        ),
      );
    }
    if (move.kind == MoveKind.heal || move.kind == MoveKind.barehanded) {
      flights.add(
        CardFlight(
          target,
          start,
          offTable(start),
          FlightKind.discard,
          detail: details,
          duration: inspected ? 325 : 225,
        ),
      );
    } else {
      if (before.weapon != null && before.weapon != after.weapon) {
        final previous = old.poses[Spot.weapon]!;
        flights.add(
          CardFlight(
            before.weapon!,
            previous,
            offTable(previous),
            FlightKind.discard,
            duration: 190,
          ),
        );
      }
      flights.add(
        CardFlight(
          after.weapon!,
          start,
          next.poses[Spot.weapon]!,
          FlightKind.settle,
          lands: Spot.weapon,
          detail: details,
          duration: inspected ? 325 : 265,
        ),
      );
    }
    if (after.number != before.number) {
      final carry = after.cards.first;
      final from = old.poses[Spot.values[before.slots.indexOf(carry)]]!;
      flights.add(
        CardFlight(
          carry,
          from,
          next.poses[Spot.first]!,
          FlightKind.carry,
          start: 115,
          duration: 330,
          lands: Spot.first,
        ),
      );
      flights.addAll(_draw(next, 1, 310));
    }
    return TableMotion(flights, after.draw.length);
  }
}
