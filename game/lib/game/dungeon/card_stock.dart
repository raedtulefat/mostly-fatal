import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'board_actions.dart';
import 'board_layout.dart';
import 'deck.dart';
import 'run.dart';

const cardBackAsset = 'assets/table/card_back.webp';

class PrintedBack extends StatelessWidget {
  const PrintedBack({super.key});

  @override
  Widget build(BuildContext context) => Image.asset(
    cardBackAsset,
    excludeFromSemantics: true,
    fit: BoxFit.fill,
    filterQuality: FilterQuality.medium,
  );
}

/// Render the same object on the table, during a flip and in the hand.
/// The reverse is drawn facing the camera, never with mirrored lettering.
class CardStock extends StatelessWidget {
  const CardStock({
    super.key,
    required this.pose,
    required this.child,
    this.mark,
    this.stack = 1,
  });
  final CardPose pose;
  final Widget child;
  final Color? mark;
  final int stack;

  @override
  Widget build(BuildContext context) {
    final angle = (pose.turn - (pose.turn > .5 ? 1 : 0)) * math.pi;
    final width = pose.width;
    final radius = BorderRadius.circular(width * .065);
    final depth = math.max(1.6, width * .014);
    final base = BoardLayout.layerStep * (width * (stack - 1));
    final lift = pose.lift;
    final offset = width * (.031 + .083 * lift);
    final edge = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, width, pose.height),
      Radius.circular(width * .065),
    );
    return Transform.rotate(
      angle: pose.angle,
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, .32 / width)
          ..rotateY(angle),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: const Color(0xb6000000),
                blurRadius: width * (.045 + .056 * lift) + base.dx * .35,
                offset: base * 1.18 + Offset(offset * .66, depth + offset),
              ),
              BoxShadow(
                color: const Color(0x970f0300),
                blurRadius: width * .016,
                offset: base + Offset(.65, depth + 1),
              ),
              if (mark != null)
                BoxShadow(
                  color: mark!.withValues(alpha: .60),
                  blurRadius: 13,
                  spreadRadius: 3,
                ),
            ],
          ),
          child: CustomPaint(
            painter: _PaperEdge(edge, depth, stack),
            foregroundPainter: _Rim(edge, mark),
            child: ClipRRect(borderRadius: radius, child: child),
          ),
        ),
      ),
    );
  }
}

class _PaperEdge extends CustomPainter {
  const _PaperEdge(this.face, this.depth, this.count);
  final RRect face;
  final double depth;
  final int count;

  // Small offsets in paper thicknesses, indexed from the bottom so the
  // exposed leaves don't shuffle as the top cards come off.
  static const _paper = [
    (Color(0xff452615), 0.0, 0.0),
    (Color(0xffc59461), -.3, 1.2),
    (Color(0xff885432), -.2, .5),
    (Color(0xffeed097), .6, -2.3),
    (Color(0xff9f6c3e), .3, .9),
    (Color(0xff59331e), -.8, .3),
    (Color(0xff102626), .8, -3.4),
    (Color(0xffeab775), -.3, -1.8),
    (Color(0xffae774e), .4, 1.4),
    (Color(0xffce9f69), 0.0, 2.7),
    (Color(0xff60351c), .2, .3),
    (Color(0xff91603e), -.9, .6),
    (Color(0xffedbb80), .1, -1.6),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    if (count > 1) {
      // The bottom of the deck is offscreen. Paint just the exposed
      // right edge, with a few uneven leaves catching the light.
      final step = BoardLayout.layerStep * size.width;
      canvas.save();
      canvas.clipRect(
        Rect.fromLTRB(
          size.width - face.trRadiusX - 1,
          0,
          size.width + step.dx * count + depth,
          size.height + step.dy * count + depth,
        ),
      );
      for (var i = count - 1; i > 0; i--) {
        final (color, x, y) = _paper[(count - 1 - i) % _paper.length];
        paint.color = color;
        final shift = Offset(
          depth * .32 + step.dx * (i + x),
          depth + step.dy * (i + y),
        );
        canvas.drawRRect(face.shift(shift), paint);
      }
      canvas.restore();
    }
    paint.color = const Color(0xff43200f);
    canvas.drawRRect(face.shift(Offset(depth * .32, depth)), paint);
    paint.shader = const LinearGradient(
      colors: [
        Color(0xfff9dd9d),
        Color(0xffad723a),
        Color(0xff754420),
        Color(0xffd5a770),
        Color(0xff8b5928),
      ],
    ).createShader(Offset.zero & size);
    canvas.drawRRect(
      face.shift(Offset(.25, math.min(1.6, depth * .66))),
      paint,
    );
    canvas.drawRRect(face, Paint()..color = const Color(0xff23170f));
  }

  @override
  bool shouldRepaint(_PaperEdge old) =>
      old.face != face || old.depth != depth || old.count != count;
}

class _Rim extends CustomPainter {
  const _Rim(this.face, this.mark);
  final RRect face;
  final Color? mark;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(.85, size.width * .006);
    paint.shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xfff6d292),
        Color(0x89eac680),
        Color(0x30321008),
        Color(0x9e140b02),
      ],
    ).createShader(Offset.zero & size);
    canvas.drawRRect(face.deflate(paint.strokeWidth / 2), paint);
    if (mark != null) {
      canvas.drawRRect(
        face.inflate(1.3),
        Paint()
          ..color = mark!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
    }
  }

  @override
  bool shouldRepaint(_Rim old) => old.face != face || old.mark != mark;
}

/// The back reads like the inscription on one card. Its text describes
/// the current position, including a lethal hit or an exhausted heal.
class CardDetailsBack extends StatelessWidget {
  const CardDetailsBack({super.key, required this.run, required this.spot});
  final DungeonRun run;
  final Spot spot;

  static String effect(Spot spot, DungeonRun run) {
    final card = spot.card(run)!;
    final power = card.power;
    switch (card.kind) {
      case Encounter.weapon:
        if (spot == Spot.weapon) {
          final last = run.lastKill;
          if (last == null)
            return 'Equipped. Blocks up to $power damage against any monster.';
          if (last.power == 2)
            return 'Spent. No monster is weaker than the ${last.name}.';
          return 'Blocks up to $power damage. After the ${last.name}, only monsters below power ${last.power} qualify.';
        }
        final old = run.weapon;
        return 'Blocks up to $power damage. ${old == null ? "The first fight can be against any monster." : "Replaces the ${old.name} and resets the limit."}';
      case Encounter.health:
        if (run.healUsed)
          return 'Healing already used. This item costs one move and restores no HP.';
        final gain = run.hpChange(Move.heal(card));
        if (run.isFinalRoom &&
            run.movesLeft == 1 &&
            run.hp + gain == DungeonRun.maxHp) {
          return 'Finishes the run at 20 HP with $power bonus points.';
        }
        if (gain == 0)
          return 'You have full health. This item still uses the room’s only heal.';
        return 'Restores $gain HP, bringing you to ${run.hp + gain} of 20. One heal per room.';
      case Encounter.monster:
        final result = power >= run.hp
            ? 'A barehanded fight is fatal.'
            : 'Barehanded, you lose $power HP.';
        final weapon = run.weapon;
        if (weapon == null) return '$result You have no weapon equipped.';
        final move = Move.attack(card);
        if (run.blocked(move) != null)
          return '$result The ${weapon.name} can’t fight this monster.';
        final damage = -run.hpChange(move);
        return '$result With the ${weapon.name}, you take $damage damage.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = spot.card(run)!;
    const gold = Color(0xffffcd78);
    const cream = Color(0xffffefce);
    final kind = switch (card.kind) {
      Encounter.monster => 'Monster',
      Encounter.health => 'Health',
      Encounter.weapon => spot.inRoom ? 'Weapon' : 'Equipped',
    };
    final detail = effect(spot, run);
    return Semantics(
      liveRegion: true,
      label:
          '${card.name}, $kind, power ${card.power}. ${card.details.flavour} $detail',
      excludeSemantics: true,
      child: FittedBox(
        child: SizedBox(
          width: 320,
          height: 480,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const PrintedBack(),
              Positioned.fill(
                top: 42,
                bottom: 42,
                left: 21,
                right: 21,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(
                      color: const Color(0xffbb8f4c),
                      width: 1.6,
                    ),
                    gradient: const RadialGradient(
                      radius: .85,
                      colors: [Color(0xff183339), Color(0xff0a1a1e)],
                    ),
                    boxShadow: const [
                      BoxShadow(color: Color(0xff000000), blurRadius: 15),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 15,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: 366,
                          maxWidth: 246,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 8,
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Image.asset(
                              card.details.icon,
                              width: 44,
                              height: 44,
                              color: gold,
                              filterQuality: FilterQuality.medium,
                            ),
                            Text(
                              '$kind  ·  ${card.power}',
                              style: const TextStyle(
                                fontFamily: 'Crimson Pro',
                                color: gold,
                                fontSize: 22,
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                card.name,
                                style: const TextStyle(
                                  fontFamily: 'mostly-fatal',
                                  fontSize: 36,
                                  height: 1.12,
                                  color: cream,
                                ),
                              ),
                            ),
                            Text(
                              card.details.flavour,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'Crimson Pro',
                                color: Color(0xffe9d1a8),
                                fontSize: 20,
                                height: 1.05,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                            const Filigree(),
                            Text(
                              detail,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'Crimson Pro',
                                fontSize: 21,
                                height: 1.1,
                                color: cream,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class Filigree extends StatelessWidget {
  const Filigree({super.key});
  @override
  Widget build(BuildContext context) {
    const gold = Color(0xffd6a55c);
    const arm = Flexible(child: Divider(color: gold, height: 1, thickness: 1));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Row(
        children: [
          arm,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7),
            child: Transform.rotate(
              angle: math.pi / 4,
              child: const ColoredBox(
                color: gold,
                child: SizedBox.square(dimension: 6),
              ),
            ),
          ),
          arm,
        ],
      ),
    );
  }
}
