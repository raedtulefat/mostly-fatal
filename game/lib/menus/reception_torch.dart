import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'reception_dust.dart';

class ReceptionTorch extends StatefulWidget {
  const ReceptionTorch({super.key});

  // Source pixels. Only the ceiling stretches to cover the status bar.
  // Measure from the bottom so the fire always meets the lip of the bowl.
  static final _bounds = const Rect.fromLTRB(
    368,
    18,
    772,
    408,
  ).expandToInclude(ReceptionDust.bounds);
  static const _rim = Offset(601.5, 264);

  static Widget overPainting(
    BuildContext context,
    Widget art,
    int? frame,
    bool sync,
  ) {
    if (frame == null) return art;
    return Stack(
      fit: StackFit.expand,
      children: [
        art,
        Positioned(
          left: _bounds.left,
          bottom: 941 - _bounds.bottom,
          width: _bounds.width,
          height: _bounds.height,
          child: const ReceptionTorch(),
        ),
      ],
    );
  }

  @override
  State<ReceptionTorch> createState() => _ReceptionTorchState();
}

class _ReceptionTorchState extends State<ReceptionTorch>
    with SingleTickerProviderStateMixin {
  final _frame = ValueNotifier(0);
  late final _painter = _Fire(_frame);
  late final Ticker _ticker = createTicker((elapsed) {
    _frame.value =
        elapsed.inMicroseconds * _Fire.fps ~/ Duration.microsecondsPerSecond;
  });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ticker.stop();
      _frame.value = 0;
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(child: CustomPaint(painter: _painter)),
  );
}

class _Fire extends CustomPainter {
  _Fire(this.frame) : super(repaint: frame);
  final ValueNotifier<int> frame;
  final _dust = ReceptionDust();
  static const fps = 24;

  // Twelve beats, with the same sideways movement arriving progressively
  // later at the shoulders, neck and tip. The root never moves.
  static const _height = <double>[
    84,
    89,
    86,
    76,
    78,
    85,
    92,
    86,
    74,
    69,
    77,
    81,
  ];
  static const _curl = <double>[0, -6, -8, -2, 5, 8, 4, -1, -7, -5, 4, 8];

  static double _sample(List<double> values, double phase) {
    final index = phase.floor();
    final start = values[index % values.length];
    final end = values[(index + 1) % values.length];
    return start + (end - start) * (phase - index);
  }

  static Paint _halo(List<Color> colors) => Paint()
    ..shader = ui.Gradient.radial(Offset.zero, 1, colors, const [0, .48, 1]);

  final _shade = _halo(const [
    Color(0xff2b0e02),
    Color(0xaf2b0e02),
    Color(0x002b0e02),
  ]);
  final _bounce = _halo(const [
    Color(0xffffb32d),
    Color(0x8aff8c08),
    Color(0x00ff7200),
  ]);
  final _glow = _halo(const [
    Color(0xffffbc04),
    Color(0x9cff6400),
    Color(0x00ff3d00),
  ]);
  final _outer = Paint()
    ..shader = ui.Gradient.linear(
      const Offset(0, -92),
      const Offset(0, 0),
      const [Color(0xffff6402), Color(0xffff7802), Color(0xffffcf1f)],
      const [0, .52, 1],
    );
  final _gold = Paint()
    ..shader = ui.Gradient.linear(
      const Offset(0, -76),
      const Offset(0, 0),
      const [Color(0xffffa20a), Color(0xffffcf28), Color(0xffffe774)],
      const [0, .58, 1],
    );
  final _heart = Paint()..color = const Color(0xfffff8b1);
  final _path = Path();

  void _light(
    Canvas canvas,
    Paint paint,
    double x,
    double y,
    double rx,
    double ry,
    double opacity,
  ) {
    paint.color = Color.fromARGB((opacity * 255).round(), 255, 255, 255);
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(rx, ry);
    canvas.drawCircle(Offset.zero, 1, paint);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = frame.value / fps;
    final phase = 10 * t + .45 * math.sin(3.7 * t);
    final height = _sample(_height, phase) + 5 * math.sin(2.3 * t);
    final waist = _sample(_curl, phase) * .48;
    final shoulder = _sample(_curl, phase - 1.1);
    final neck = _sample(_curl, phase - 2.9);
    final tip = _sample(_curl, phase - 4.7) * 1.40 + 3.5 * math.sin(2.7 * t);
    final left = 28 + 6 * math.sin(12.5 * t) - waist * .5;
    final right = 37 + 9 * math.sin(16 * t + .7) + waist;
    final power = ((height - 61) / 38).clamp(0.0, 1.0);

    canvas.save();
    canvas.translate(-ReceptionTorch._bounds.left, -ReceptionTorch._bounds.top);
    _dust.paint(canvas, seconds: t, firelight: power);
    canvas.translate(ReceptionTorch._rim.dx, ReceptionTorch._rim.dy);
    // The broad light reaches the pillar and the arch. The hot orange
    // glow travels with the upper part of the flame, clear of the ledger.
    _light(canvas, _shade, -42, -54, 181, 188, .32 * (1 - power));
    _light(canvas, _bounce, -46, -height * .65, 182, 179, .19 * power);
    _light(
      canvas,
      _glow,
      shoulder * .55,
      -height * .4,
      54 + power * 15,
      height * .84,
      .69 + power * .3,
    );

    // Three cut silhouettes follow the faceted turns of the painted torch.
    _path
      ..reset()
      ..moveTo(-16, 1)
      ..lineTo(-22, -14)
      ..lineTo(-16 + waist * .4, -left)
      ..lineTo(-13 + waist * .5, -20)
      ..lineTo(-9 + waist, -height * .35)
      ..lineTo(-16 + waist, -height * .47)
      ..lineTo(-12 + waist, -height * .57)
      ..lineTo(-11 + waist, -height * .52)
      ..lineTo(shoulder - 9, -height * .61)
      ..lineTo(neck - 5, -height * .76)
      ..lineTo(tip * .8 + neck * .2 - 1.7, -height * .94)
      ..lineTo(tip, -height)
      ..lineTo(tip * .7 + neck * .3 + 2, -height * .93)
      ..lineTo(neck + 7, -height * .78)
      ..lineTo(shoulder + 10, -height * .62)
      ..lineTo(10 + waist, -height * .39)
      ..lineTo(15 + waist, -right)
      ..lineTo(16 + waist, -23)
      ..lineTo(23, -14)
      ..lineTo(16, 1)
      ..quadraticBezierTo(0, -2, -16, 1)
      ..close();
    canvas.drawPath(_path, _outer);
    _path
      ..reset()
      ..moveTo(-13, .5)
      ..lineTo(-17, -14)
      ..lineTo(-14 + waist * .45, -left * .8)
      ..lineTo(-11 + waist * .5, -17)
      ..lineTo(-7 + waist, -height * .35)
      ..lineTo(-14 + waist, -height * .47)
      ..lineTo(-12 + waist, -height * .54)
      ..lineTo(-11 + waist, -height * .49)
      ..lineTo(shoulder - 7, -height * .61)
      ..lineTo(neck - 4, -height * .76)
      ..lineTo(tip * .7 + neck * .3, -height * .92)
      ..lineTo(neck + 1, -height * .76)
      ..lineTo(shoulder + 3, -height * .6)
      ..lineTo(waist + 5, -height * .44)
      ..lineTo(10 + waist, -24)
      ..lineTo(14 + waist, -right * .96)
      ..lineTo(13 + waist, -23)
      ..lineTo(18, -13)
      ..lineTo(12, .5)
      ..quadraticBezierTo(0, -1.5, -13, .5)
      ..close();
    canvas.drawPath(_path, _gold);
    _path
      ..reset()
      ..moveTo(-8, 0)
      ..lineTo(-10, -12)
      ..lineTo(waist - 2, -height * .29)
      ..lineTo(waist - 5, -height * .43)
      ..lineTo(shoulder - 4, -height * .59)
      ..lineTo(neck, -height * .7)
      ..lineTo(shoulder - 1, -height * .59)
      ..lineTo(waist - 2, -height * .43)
      ..lineTo(waist + 4, -height * .31)
      ..lineTo(waist + 4, -height * .26)
      ..lineTo(10, -14)
      ..lineTo(8, 0)
      ..close()
      ..moveTo(-9, -2)
      ..lineTo(-15, -19)
      ..lineTo(-10, -13)
      ..close();
    canvas.drawPath(_path, _heart);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Fire old) => frame != old.frame;
}
