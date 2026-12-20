import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show EdgeInsets;

import 'board_actions.dart';
import 'deck.dart';
import 'run.dart';

/// One transform for a card at rest, in the hand, or in flight. Lift controls
/// its shadow. A turn of one shows the reverse, zero the face.
class CardPose {
  const CardPose(
    this.centre,
    this.width, {
    this.angle = 0,
    this.lift = 0,
    this.turn = 0,
  });
  final Offset centre;
  final double width, angle, lift, turn;
  double get height => width * 1.5;
  Rect get rect =>
      Rect.fromCenter(center: centre, width: width, height: height);

  CardPose shifted(Offset by) =>
      CardPose(centre + by, width, angle: angle, lift: lift, turn: turn);

  Offset rotate(Offset local) {
    final c = math.cos(angle), s = math.sin(angle);
    return Offset(local.dx * c - local.dy * s, local.dx * s + local.dy * c);
  }

  /// Invert the rotation used to paint. A visible corner is still a target.
  bool contains(Offset point) {
    final d = point - centre;
    final c = math.cos(angle), s = math.sin(angle);
    final local = Offset(d.dx * c + d.dy * s, d.dy * c - d.dx * s);
    return RRect.fromRectAndRadius(
      rect.shift(-centre),
      Radius.circular(width * .065),
    ).contains(local);
  }

  static CardPose between(
    CardPose a,
    CardPose b,
    double t, {
    double arch = 0,
    double spin = 0,
    double rise = 0,
  }) {
    final arc = math.sin(math.pi * t);
    return CardPose(
      Offset.lerp(a.centre, b.centre, t)! - Offset(0, arch * arc),
      lerpDouble(a.width, b.width, t)!,
      angle: lerpDouble(a.angle, b.angle, t)! + spin * arc,
      lift: lerpDouble(a.lift, b.lift, t)! + rise * arc,
      turn: lerpDouble(a.turn, b.turn, t)!,
    );
  }
}

/// Sample the slight push and twist once per placement, independent of frame
/// rate, rotation and rebuilds. An equipped card stays put across rooms.
class Placement {
  Placement(this.seed);
  final int seed;

  // The pile stays put while the room changes.
  late final deckAngle =
      -(8.5 + math.Random(seed).nextDouble() * 3.5) * math.pi / 180;

  CardPose place(
    Offset centre,
    double width,
    Spot spot,
    DungeonCard card,
    DungeonRun run,
  ) {
    final held = spot == Spot.weapon;
    final deal = held ? 0 : 37 * run.number + run.flees;
    final random = math.Random(
      seed + 271 * deal + 53 * DungeonCard.deck.indexOf(card) + 11 * spot.index,
    );
    double jitter(double amount) => (random.nextDouble() * 2 - 1) * amount;
    final direction = random.nextBool() ? 1 : -1;
    final angle = direction * (held ? 4.2 + jitter(1.4) : 2.4 + jitter(1.55));
    return CardPose(
      centre +
          Offset(
            jitter(width * (held ? .045 : .021)),
            held ? 0 : jitter(width * .022),
          ),
      width,
      angle: angle * math.pi / 180,
    );
  }
}

/// The artwork reaches the physical bottom edge. Only controls and text
/// are inset above the home indicator and around camera cutouts.
class BoardLayout {
  BoardLayout(this.size, this.run, this.placement, this.safe) {
    final w = size.width, h = size.height;
    final short = h - safe.vertical < 480;
    final pad = short ? 6.0 : 12.0;
    final available = math.max(1.0, w - safe.horizontal - 2 * pad);
    final width = math.min(available, 1190.0);
    final cx = safe.left + available / 2 + pad;
    final cy = safe.top + (short ? 27.0 : 34.0);
    header = Rect.fromCenter(
      center: Offset(cx, cy),
      width: math.min(width, 860),
      height: short ? 52 : 62,
    );
    final top = header.bottom + (short ? 6 : 13);
    final statusHeight = short ? 29.0 : 45.0;
    final roomH = math.max(1.0, h - top - statusHeight);
    final maxWidth = math.min(270.0, width / 2.25);
    // Budget the visible 70% of a weapon alongside the two possible grids.
    final two = math.min(width / 2.26, roomH / 4.22);
    final four = math.min(width / 4.55, roomH / 2.36);
    final columns = two >= four ? 2 : 4;
    final rows = 4 ~/ columns;
    final cardW = math.max(1.0, math.min(math.max(two, four), maxWidth));
    final handW = cardW * (rows == 2 ? 1 : .78);
    final spacing = .14 * cardW;
    final perRow = run.isFinalRoom ? 2 : columns;
    final actualRows = run.isFinalRoom ? 1 : rows;
    final cw = run.isFinalRoom
        ? math.min(
            width / 2.26,
            math.min(cardW * 1.24, (roomH - handW * 1.05) / 1.53),
          )
        : cardW;
    final gridH = cw * 1.5 * actualRows + (actualRows - 1) * spacing;
    final gridW = cw * perRow + (perRow - 1) * spacing;
    final bottomH = handW * 1.5 * .70;
    final upper = top + (roomH - gridH - bottomH) * .5;
    for (var i = 0; i < run.slots.length; i++) {
      final card = run.slots[i];
      if (card == null) continue;
      final spot = Spot.values[i];
      final centre = Offset(
        cx - gridW / 2 + cw / 2 + i % perRow * (cw + spacing),
        upper + cw * .75 + i ~/ perRow * (cw * 1.5 + spacing),
      );
      poses[spot] = placement.place(centre, cw, spot, card, run);
    }
    final handCentre = Offset(cx, h - handW * .30);
    if (run.weapon != null) {
      poses[Spot.weapon] = placement.place(
        handCentre,
        handW,
        Spot.weapon,
        run.weapon!,
        run,
      );
    }
    final edge = upper + gridH + cw * .05;
    bottom = Rect.fromLTRB(0, edge, w, h);
    final textW = math.min(width, 600.0);
    status = Rect.fromCenter(
      center: Offset(cx, (edge + h - bottomH) / 2),
      width: textW,
      height: statusHeight,
    );
    final span = math.min(
      width,
      math.max(cardW * 2.35, math.min(760.0, w * .87)),
    );
    final side = (span - handW * 1.14) / 2;
    final handTop = h - bottomH;
    // Pin the bottom card to the corner. Only the portion above the
    // screen edge needs to clear the widest possible tilt of the weapon.
    final angle = placement.deckAngle;
    final rise = bottomH - cardW * .96;
    final right = (cardW * .5 - rise * math.sin(angle)) / math.cos(angle);
    final deckX = math.min(cardW * .33, cx - handW * .58 - right);
    deck = CardPose(Offset(deckX, h - rise), cardW, angle: angle, turn: 1);
    final clearance = math.min(safe.bottom, bottomH * .25);
    final textY = handTop + (bottomH - clearance) * .52;
    limit = Rect.fromCenter(
      center: Offset(cx + (span - side) / 2, textY),
      width: side,
      height: bottomH * .74,
    );
    invitation = Rect.fromCenter(
      center: Offset(cx, textY),
      width: span - side * 2,
      height: bottomH * .75,
    );
  }

  final Size size;
  final DungeonRun run;
  final Placement placement;
  final EdgeInsets safe;
  final poses = <Spot, CardPose>{};
  late final CardPose deck;
  late final Rect header, bottom, status, limit, invitation;

  // Paper projects down and to the right in the deck's local coordinates.
  // The painted edges and the origin of each deal use the same spacing.
  static const layerStep = Offset(.0027, .0028);

  CardPose deckTop(int count) => count <= 1
      ? deck
      : deck.shifted(-deck.rotate(layerStep * (deck.width * (count - 1))));

  Spot? at(Offset point) {
    if (bottom.contains(point)) return Spot.bottom;
    for (final e in poses.entries) {
      if (e.key.inRoom && e.value.contains(point)) return e.key;
    }
    return null;
  }

  CardPose inspection(Spot source) {
    final width = math.min(
      342.0,
      math.min(
        size.width - safe.horizontal - 38,
        (size.height - safe.vertical - 24) / 1.5,
      ),
    );
    return CardPose(
      Offset(header.center.dx, (size.height + safe.top - safe.bottom) * .5),
      width,
      angle: poses[source]!.angle * .42,
      lift: 1,
      turn: 1,
    );
  }

  CardPose held(Spot source, Offset start, Offset pointer) {
    final home = poses[source]!;
    final delta = pointer - start;
    final amount = (delta.distance / (home.width * .45)).clamp(0.0, 1.0);
    // Keep the pickup point under the finger, with a little lead to expose
    // the artwork. A weapon is pulled fully into view as it leaves the hand.
    final lead = source == Spot.weapon
        ? .51
        : source.card(run)!.kind == Encounter.weapon
        ? .38
        : .18;
    final grip = (home.centre - start) * (1 - amount * .65);
    return CardPose(
      pointer + grip - Offset(0, home.width * lead * amount),
      home.width * (1 + .055 * amount),
      angle: home.angle - .08 * (delta.dx / home.width).clamp(-1.0, 1.0),
      lift: amount,
    );
  }
}
