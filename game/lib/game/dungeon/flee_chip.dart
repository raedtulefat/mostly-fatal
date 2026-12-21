import 'dart:math' as math;
import 'dart:ui' as ui show Image;
import 'dart:ui' show SemanticsHitTestBehavior;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import 'board_layout.dart';
import 'flee_sheet.dart';
import 'run.dart';

/// A flight owns one pending move. Only after it comes to rest and the short
/// pause elapses may the room start sliding under the deck.
sealed class FleeMotion {
  FleeMotion(this.run, this.flightMs, int settleMs)
    : duration = Duration(milliseconds: flightMs + settleMs + pause);

  static const pause = 90;
  final DungeonRun run;
  // First contact with the table, before the rebound or skid.
  final int flightMs;
  final Duration duration;
  ChipPose at(BoardLayout board, double ms);
}

// For a parabola between two points, these are their distances from
// the desired apex. Return the height above the chord at its midpoint.
double _arcHeight(double a, double b) {
  final root = (math.sqrt(math.max(0, a)) + math.sqrt(math.max(0, b))) / 2;
  return root * root;
}

// A throw straight up turns around the horizontal axis. Rotate that axis
// with the stroke so the leading edge tips in the direction of travel.
double _flipAxis(Offset direction) => math.atan2(direction.dx, -direction.dy);

/// A tap throws the chip from the pile into the middle of the room. Sample
/// once per throw in card units, so a resize keeps the same landing.
class FleeToss extends FleeMotion {
  FleeToss(BoardLayout board) : super(board.run, flight, rebound) {
    final random = math.Random(
      board.placement.seed + 911 * run.number + 137 * run.flees,
    );
    scatter = Offset.fromDirection(
      random.nextDouble() * math.pi * 2,
      .24 * math.sqrt(random.nextDouble()),
    );
    turn = (random.nextBool() ? 1 : -1) * (.07 + random.nextDouble() * .12);
  }

  static const flight = 520;
  static const rebound = 104;
  late final Offset scatter;
  late final double turn;

  @override
  ChipPose at(BoardLayout board, double ms) {
    final start = board.flee.center;
    final landing = board.room.center + scatter * board.deck.width;
    final impact = Offset.lerp(start, landing, .965)!;
    final t = (ms / flight).clamp(0.0, 1.0);
    final hop = ((ms - flight) / rebound).clamp(0.0, 1.0);
    final ground = t < 1
        ? Offset.lerp(start, impact, t)!
        : Offset.lerp(impact, landing, hop * (2 - hop))!;

    // The table already recedes up the screen. Choose an arc whose apex is
    // above the landing even on a tall phone, with room to clear the header.
    final rise = start.dy - impact.dy;
    final overshoot = math.min(
      math.max(board.chipDiameter * 1.25, rise * .32),
      math.max(0.0, impact.dy - board.header.bottom - board.chipDiameter * .68),
    );
    final height = _arcHeight(rise + overshoot, overshoot);
    // The small rebound retains one fifth of the launch speed.
    final lift = 4 * t * (1 - t) + .04 * 4 * hop * (1 - hop);
    return ChipPose(
      ground: ground,
      lift: lift,
      height: lift * height,
      axis: _flipAxis(impact - start),
      // Constant angular speed in the air. The impulse on contact kills the
      // spin, leaving the face upright through the rebound and pause.
      flip: t * 2 * math.pi,
      angle: turn * (.92 * t + .08 * hop) + turn.sign * .08 * lift,
    );
  }
}

/// The pointer keeps its grip on the chip even if it started on the rim.
class FleeDrag {
  FleeDrag(this.pointer, this.run, this.start, this._time) : _last = start;

  final int pointer;
  final DungeonRun run;
  final Offset start;
  Duration _time;
  Offset _last;
  Offset velocity = Offset.zero;
  bool lifted = false;

  void track(Offset point, Duration time) {
    // Smooth the last few samples in real time. Include the release sample
    // so stopping to aim before lifting a finger drains the momentum.
    final dt = (time - _time).inMicroseconds / Duration.microsecondsPerSecond;
    if (dt > 0) {
      final weight = 1 - math.exp(-dt / .032);
      velocity = Offset.lerp(velocity, (point - _last) / dt, weight)!;
    }
    _last = point;
    _time = time;
    lifted |= (point - start).distance >= 7;
  }

  Offset centre(BoardLayout board) =>
      board.constrainChip(board.flee.center + (_last - start));
}

/// Distance chooses the turns. The last part of the stroke supplies the
/// forward speed and the axis, even if the player changed direction.
class FleeFlick extends FleeMotion {
  factory FleeFlick(BoardLayout board, Offset centre, Offset velocity) {
    final bounds = board.chipBounds;
    final release = Offset(
      (centre.dx - bounds.left) / bounds.width,
      (centre.dy - bounds.top) / bounds.height,
    );
    final stroke = centre - board.flee.center;
    final toRoom = board.room.center - board.flee.center;
    final reach = stroke.distance / toRoom.distance;
    final turns = reach < .4
        ? 1
        : reach < .8
        ? 2
        : 3;

    // A pause drains the speed but the gesture still gives the flip a direction.
    final aim = stroke == Offset.zero ? toRoom : stroke;
    final speed = velocity.distance;
    final heading = speed < 45 ? aim / aim.distance : velocity / speed;
    final rate = speed < 45 ? 0.0 : math.min(32.0, speed / board.chipDiameter);
    final travel = rate * (.072 + .003 * rate);
    final bend = (aim.dx * heading.dy - aim.dy * heading.dx) / aim.distance;
    final rise = .43 + .20 * math.min(1.0, reach) + .32 * (rate / 32);
    return FleeFlick._(board.run, release, heading, travel, rise, bend, turns);
  }

  FleeFlick._(
    DungeonRun run,
    this.release,
    this.heading,
    this.travel,
    this.rise,
    this.bend,
    this.turns,
  ) : super(run, flightFor(turns), settle);

  // Give even the longest flick at least twelve frames per turn at 60 Hz.
  static int flightFor(int turns) => 300 + (turns - 1) * 155;
  static const settle = 80;
  static const _heldHeight = .105;
  static const _heldLift = .065;

  final Offset release; // Fraction of the playable area.
  final Offset heading;
  final double travel, rise; // In chip diameters.
  final double bend;
  final int turns;
  late final double _axis = _flipAxis(heading);
  late final double _twist = .11 * heading.dx - .052 * heading.dy + .13 * bend;
  BoardLayout? _board;
  late _FlickPath _path;

  static ChipPose held(BoardLayout board, Offset centre) => ChipPose(
    ground: centre,
    lift: _heldLift,
    height: board.chipDiameter * _heldHeight,
  );

  _FlickPath _project(BoardLayout board) {
    final d = board.chipDiameter;
    final bounds = board.chipBounds;
    final start =
        bounds.topLeft +
        Offset(release.dx * bounds.width, release.dy * bounds.height);

    // Shorten the throw along its own bearing when it reaches an edge.
    var distance = travel * d;
    void limit(double from, double direction, double low, double high) {
      if (direction == 0) return;
      final edge = direction < 0 ? low : high;
      distance = math.min(distance, (edge - from) / direction);
    }

    limit(start.dx, heading.dx, bounds.left, bounds.right);
    limit(start.dy, heading.dy, bounds.top, bounds.bottom);
    final end = start + heading * math.max(0, distance);

    // In the air horizontal speed is constant. On the table it falls to
    // zero, so the skid covers half the distance at the incoming speed.
    final impact = Offset.lerp(start, end, flightMs / (flightMs + settle / 2))!;
    final y = start.dy - _heldHeight * d;
    final ceiling = board.header.bottom + .52 * d;
    final target = rise * d * (1 - .36 * math.max(0.0, heading.dy));
    final arc = _arcHeight(target, target + (y - impact.dy).abs());
    final headroom = _arcHeight(y - ceiling, impact.dy - ceiling);

    // Preserve depth even against the header. Reserve space for the growing
    // radius first, then use the remaining headroom for upward travel.
    final lift = math.min(.46 * arc / d, math.min(.78, headroom / (.12 * d)));
    final growth = .12 * lift * d;
    final height = math.min(arc, math.max(0.0, headroom - growth));

    // A small lateral projection keeps a vertical toss readable. Curving
    // the fingertip at release banks the chip towards that side.
    final across = (board.room.center.dx - start.dx) / board.size.width;
    final drift = d * (.48 * across * heading.dy.abs() + .16 * bend);
    final left = _arcHeight(start.dx - bounds.left, impact.dx - bounds.left);
    final right = _arcHeight(bounds.right - start.dx, bounds.right - impact.dx);
    return _FlickPath(
      start,
      impact,
      end,
      height,
      lift,
      drift.clamp(growth - left, right - growth),
    );
  }

  @override
  ChipPose at(BoardLayout board, double ms) {
    if (!identical(board, _board)) {
      _path = _project(board);
      _board = board;
    }
    final t = (ms / flightMs).clamp(0.0, 1.0);
    final s = ((ms - flightMs) / settle).clamp(0.0, 1.0);
    final arc = 4 * t * (1 - t);
    final skid = s * (2 - s);
    final ground = t < 1
        ? Offset.lerp(_path.start, _path.impact, t)!
        : Offset.lerp(_path.impact, _path.end, skid)!;
    // Rock on the leading rim at contact, without bouncing off the table.
    final rock = .7 * s * (1 - s) * (1 - s);
    return ChipPose(
      ground: ground,
      height:
          board.chipDiameter * (_heldHeight * (1 - t) + .5 * math.sin(rock)) +
          _path.height * arc,
      drift: _path.drift * arc,
      lift: _heldLift * (1 - t) + _path.lift * arc,
      flip: t * turns * (2 * math.pi),
      axis: _axis,
      angle: _twist * (.90 * t + .10 * skid + .16 * arc),
      rock: rock,
    );
  }
}

class _FlickPath {
  const _FlickPath(
    this.start,
    this.impact,
    this.end,
    this.height,
    this.lift,
    this.drift,
  );
  final Offset start, impact, end;
  final double height, lift, drift;
}

class ChipPose {
  const ChipPose({
    this.ground = Offset.zero,
    this.lift = 0,
    this.height = 0,
    this.drift = 0,
    this.flip = 0,
    this.axis = 0,
    this.angle = 0,
    this.rock = 0,
  });
  final Offset ground;
  final double lift, height, drift, flip, axis, angle, rock;

  Offset get centre => ground + Offset(drift, -height);
  double get scale => 1 / (1 - .19 * lift);
  double get _phase => flip % (2 * math.pi);
  bool get reverse => _phase > math.pi / 2 && _phase < math.pi * 1.5;

  // Fold each revolution into the pitch of the cap facing the player.
  double get pitch {
    if (reverse) return _phase - math.pi;
    return (_phase < math.pi ? _phase : _phase - 2 * math.pi) + rock;
  }
}

/// The board owns the complete pointer sequence, including cancellation.
/// Keyboard and assistive activation use the same high toss as a tap.
class FleeButton extends StatefulWidget {
  const FleeButton({super.key, required this.diameter, required this.onFlee});
  final double diameter;
  final VoidCallback onFlee;

  @override
  State<FleeButton> createState() => _FleeButtonState();
}

class _FleeButtonState extends State<FleeButton> {
  bool _focused = false, _hovered = false;

  @override
  Widget build(BuildContext context) => Semantics(
    key: const ValueKey('flee'),
    label: 'Flee',
    button: true,
    // The web engine otherwise queues raw presses on a tappable semantics
    // node for up to 200 ms, turning quick flicks into clicks. Send pointers
    // straight to the board while preserving the assistive tap action.
    hitTestBehavior: kIsWeb
        ? SemanticsHitTestBehavior.transparent
        : SemanticsHitTestBehavior.defer,
    onTap: widget.onFlee,
    child: FocusableActionDetector(
      mouseCursor: SystemMouseCursors.grab,
      onShowFocusHighlight: (value) => setState(() => _focused = value),
      onShowHoverHighlight: (value) => setState(() => _hovered = value),
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onFlee();
            return null;
          },
        ),
      },
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: _focused
              ? Border.all(color: const Color(0xffffefcf), width: 2)
              : _hovered
              ? Border.all(color: const Color(0xffffce80), width: 1.5)
              : null,
        ),
        child: Center(
          child: SizedBox.square(
            dimension: widget.diameter,
            child: _ChipArt(diameter: widget.diameter),
          ),
        ),
      ),
    ),
  );
}

/// A single moving chip above the cards, first under the finger and then
/// driven by the board clock. Only the chip layer repaints on each tick.
class FleeFlight extends StatelessWidget {
  const FleeFlight({
    super.key,
    required this.layout,
    required this.animation,
    required this.sample,
  });

  final BoardLayout layout;
  final Listenable animation;
  final ChipPose Function() sample;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      child: RepaintBoundary(
        child: _ChipArt(
          diameter: layout.chipDiameter,
          animation: animation,
          sample: sample,
        ),
      ),
    ),
  );
}

class _ChipArt extends StatelessWidget {
  const _ChipArt({required this.diameter, this.animation, this.sample});

  final double diameter;
  final Listenable? animation;
  final ChipPose Function()? sample;

  Widget _paint(ui.Image sheet) => CustomPaint(
    key: const ValueKey('flee-chip'),
    willChange: animation != null,
    painter: _ChipPainter(sheet, diameter, animation, sample),
  );

  @override
  Widget build(BuildContext context) {
    final sheet = FleeSheet.image;
    if (sheet != null) return _paint(sheet);
    // Resuming a saved room can skip the opening deal and its loading gate.
    return FutureBuilder<void>(
      future: FleeSheet.load(),
      builder: (_, _) {
        final ready = FleeSheet.image;
        return ready == null ? const SizedBox.shrink() : _paint(ready);
      },
    );
  }
}

/// Project a solid disc from one texture. The resting chip exercises the
/// same image draws as both caps, the wall and the shadow during a throw.
class _ChipPainter extends CustomPainter {
  _ChipPainter(this.sheet, this.diameter, Listenable? animation, this.sample)
    : super(repaint: animation);

  final ui.Image sheet;
  final double diameter;
  final ChipPose Function()? sample;
  static final _ink = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.medium;
  static final _shade = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.low;

  @override
  void paint(Canvas canvas, Size size) {
    final pose = sample?.call() ?? ChipPose(ground: size.center(Offset.zero));
    final lift = pose.lift;
    final pitch = pose.pitch;
    final face = math.cos(pitch).abs();
    final ground = pose.ground;

    // The shadow stays on the table. Fade between two baked blur radii.
    canvas.save();
    // The light stays above the left of the table, independent of spin.
    canvas.translate(
      ground.dx + diameter * (.04 + lift * .27),
      ground.dy + diameter * (.07 + lift * .13),
    );
    canvas.rotate(pose.axis);
    canvas.scale(1, .22 + .78 * face + .32 * lift * (1 - face));
    void shadow(Rect cell, double span, double opacity) {
      if (opacity <= 0) return;
      canvas.drawImageRect(
        sheet,
        cell,
        Rect.fromCircle(center: Offset.zero, radius: diameter * span / 2),
        _shade..color = Color.fromRGBO(255, 255, 255, opacity),
      );
    }

    shadow(
      FleeSheet.contact,
      FleeSheet.contactSpan,
      .85 * (1 - lift) * (1 - lift),
    );
    shadow(FleeSheet.diffuse, FleeSheet.diffuseSpan, .38 * lift * (2 - lift));
    canvas.restore();

    canvas.save();
    final centre = pose.centre;
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate(pose.axis);
    final d = diameter * pose.scale;
    final depth = d * .135 * math.sin(pitch);
    void part(Rect cell, double y, double width, double height) {
      canvas.drawImageRect(
        sheet,
        cell,
        Rect.fromCenter(center: Offset(0, y), width: width, height: height),
        _ink,
      );
    }

    // The far cap and sidewall fill the space behind the visible artwork.
    // At exactly 90 degrees only the solid edge is visible.
    if (depth.abs() > .01) {
      final width = .984 * d;
      if (face > .005) part(FleeSheet.cap, depth / 2, width, width * face);
      part(FleeSheet.wall, 0, width, depth.abs());
    }
    if (face > .005) {
      final width = d / FleeSheet.faceFill;
      // Tilt the disc around its travel axis without turning the print
      // sideways at launch. The underside is viewed from the opposite side.
      canvas.translate(0, -depth / 2);
      canvas.scale(1, face);
      final printAngle = pose.angle - pose.axis;
      canvas.rotate(pose.reverse ? -printAngle : printAngle);
      part(pose.reverse ? FleeSheet.back : FleeSheet.front, 0, width, width);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ChipPainter old) =>
      sheet != old.sheet || diameter != old.diameter || sample != old.sample;
}
