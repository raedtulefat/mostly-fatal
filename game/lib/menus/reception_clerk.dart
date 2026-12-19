import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';

import 'clerk_gaze.dart';

class ReceptionClerk extends StatefulWidget {
  const ReceptionClerk({super.key});

  @override
  State<ReceptionClerk> createState() => _ReceptionClerkState();
}

class _ReceptionClerkState extends State<ReceptionClerk>
    with SingleTickerProviderStateMixin {
  final _pose = _Pose();
  late final Ticker _ticker = createTicker(_pose.advance);
  ImageInfo? _frame;
  ImageStream? _stream;
  late final _listener = ImageStreamListener((image, sync) {
    _frame?.dispose();
    _frame = image;
    if (!sync) setState(() {});
  });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stream = const AssetImage('assets/menu/clerk.png')
        .resolve(createLocalImageConfiguration(context));
    if (stream.key != _stream?.key) {
      _stream?.removeListener(_listener);
      _stream = stream..addListener(_listener);
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _ticker.stop();
      _pose.reset();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _pose.dispose();
    _stream?.removeListener(_listener);
    _frame?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _frame?.image;
    if (image == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(painter: _ClerkPainter(image, _pose)),
      ),
    );
  }
}

class _Pose extends ChangeNotifier {
  final gaze = ClerkGaze(math.Random());
  Duration _previous = Duration.zero;
  double time = 0;
  Offset eyes = Offset.zero;
  double tilt = 0;

  void reset() {
    _previous = Duration.zero;
    eyes = Offset.zero;
    tilt = 0;
    notifyListeners();
  }

  void advance(Duration elapsed) {
    // Don't skip a whole stare when returning from a suspended app.
    final dt = math.min(.1, (elapsed - _previous).inMicroseconds / 1e6);
    _previous = elapsed;
    time += dt;
    eyes = gaze.sample(time);
    final target = gaze.locked
        ? 0.0
        : .033 * math.sin(time * 1.12) +
              .016 * math.sin(time * 2.43) +
              eyes.dy * .055;
    tilt += (target - tilt) * (1 - math.exp(-dt * 5));
    notifyListeners();
  }
}

class _ClerkPainter extends CustomPainter {
  _ClerkPainter(this.atlas, this.pose) : super(repaint: pose);
  final ui.Image atlas;
  final _Pose pose;
  final _paint = Paint()..filterQuality = FilterQuality.medium;
  final _shadow = Paint()
    ..color = const Color(0xaa210c04)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15);
  static Paint _fade(Color color) {
    final clear = color.withAlpha(0);
    return Paint()
      ..shader = ui.Gradient.linear(
        const Offset(-26, 0),
        const Offset(26, 0),
        [clear, color, color, clear],
        const [0, .36, .64, 1],
      );
  }

  final _amber = _fade(const Color(0xffff941e));
  final _core = _fade(const Color(0xffffe598));
  final _glow = _fade(const Color(0xbaff6500))
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1254);
    canvas.drawOval(const Rect.fromLTRB(110, 1150, 1150, 1210), _shadow);
    const torso = Rect.fromLTRB(0, 530, 1254, 1254);
    canvas.drawImageRect(atlas, torso, torso, _paint);
    // Pivot at the cheek resting on the raised fingers.
    canvas.translate(376, 623);
    canvas.rotate(pose.tilt);
    canvas.scale(1.19);
    canvas.translate(-420, -360);
    const skull = Rect.fromLTRB(0, 0, 1254, 510);
    canvas.drawImageRect(atlas, skull, skull, _paint);
    _eye(canvas, 451, 286, .83, .11);
    _eye(canvas, 629, 236, 1, -.44);
    canvas.restore();
  }

  // The top edge follows the overhanging brow. Let the ends taper into shadow.
  final _ember = Path()
    ..moveTo(-26, -7)
    ..lineTo(11, -9)
    ..lineTo(26, -6)
    ..lineTo(12, 6)
    ..lineTo(-5, 9)
    ..lineTo(-18, 5)
    ..close();

  void _eye(Canvas canvas, double x, double y, double scale, double angle) {
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(scale);
    canvas.translate(pose.eyes.dx * 18, pose.eyes.dy * 10 - pose.eyes.dx * 5);
    canvas.rotate(angle);
    canvas.drawPath(_ember, _glow);
    canvas.drawPath(_ember, _amber);
    canvas.scale(.68, .56);
    canvas.drawPath(_ember, _core);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ClerkPainter old) =>
      old.atlas != atlas || old.pose != pose;
}
