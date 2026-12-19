import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

class HangingTitle extends StatefulWidget {
  const HangingTitle({super.key, required this.topInset});
  final double topInset;

  @override
  State<HangingTitle> createState() => _HangingTitleState();
}

class _HangingTitleState extends State<HangingTitle>
    with TickerProviderStateMixin {
  late final _idle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  );
  late final _nudge = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
    value: 1,
  );
  late final _motion = Listenable.merge([_idle, _nudge]);
  late final _listener = ImageStreamListener((frame, synchronous) {
    _frame?.dispose();
    if (synchronous) {
      _frame = frame;
    } else {
      setState(() => _frame = frame);
    }
  });
  ImageStream? _stream;
  ImageInfo? _frame;
  double _direction = 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stream = const AssetImage('assets/menu/title-slab.png')
        .resolve(createLocalImageConfiguration(context));
    if (stream.key != _stream?.key) {
      _stream?.removeListener(_listener);
      _stream = stream..addListener(_listener);
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _idle.value = 0;
      _nudge.value = 1;
    } else if (!_idle.isAnimating) {
      _idle.repeat();
    }
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _frame?.dispose();
    _idle.dispose();
    _nudge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final space = math.max(0.0, box.maxHeight - widget.topInset);
        final width = math.min(
          490.0,
          math.min(box.maxWidth * .92, space * 2.72),
        );
        if (width <= 0) return const SizedBox.shrink();
        final height = width * 731 / 2152;
        final top = widget.topInset + math.min(16.0, space - height);
        final image = _frame?.image;
        return Align(
          alignment: Alignment.topCenter,
          child: Semantics(
            header: true,
            label: 'Mostly Fatal. An Entirely Avoidable Adventure',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTapUp: reduced
                  ? null
                  : (tap) {
                      if (_nudge.isAnimating) return;
                      _direction = tap.localPosition.dx < width / 2 ? 1 : -1;
                      _nudge.forward(from: 0);
                    },
              child: RepaintBoundary(
                child: CustomPaint(
                  size: Size(width, top + height),
                  painter: image == null
                      ? null
                      : _SignPainter(
                          image,
                          _idle,
                          _nudge,
                          () => _direction,
                          _motion,
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// The source doubles as a sprite sheet. Keep the sockets on the rigid slab
// and isolate one full repeating pair of links from each side above them.
class _SignPainter extends CustomPainter {
  _SignPainter(
    this.image,
    this.idle,
    this.nudge,
    this.direction,
    Listenable motion,
  ) : super(repaint: motion);
  final ui.Image image;
  final Animation<double> idle, nudge;
  final double Function() direction;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 2152;
    final length = size.height / scale - 731 + 104;
    final phase = idle.value * 2 * math.pi;
    final t = nudge.value;
    final impulse =
        direction() * math.sin(t * math.pi * 5) * math.pow(1 - t, 3);
    final angle =
        .037 * math.sin(phase * 6) + .012 * math.sin(phase * 5) + .19 * impulse;
    // The top links pivot at y = 0. Both lower ends trace the same arc,
    // so the board stays level and the links never slide along the ceiling.
    final lowerEnd = Offset(length * math.sin(angle), length * math.cos(angle));
    final paint = Paint()..filterQuality = FilterQuality.medium;
    canvas.save();
    canvas.scale(scale);
    for (final x in [435.0, 1721.0]) {
      canvas.save();
      canvas.translate(x, 0);
      canvas.rotate(-angle);
      final links = Rect.fromLTWH(x - 59, 0, 118, 110);
      // Extend past the pivot so even a partial link covers the top edge.
      for (var y = length - 104; y > -130; y -= links.height) {
        canvas.drawImageRect(
          image,
          links,
          Rect.fromLTWH(-59, y, links.width, links.height + .5),
          paint,
        );
      }
      canvas.restore();
    }
    const board = Rect.fromLTRB(0, 104, 2152, 731);
    canvas.drawImageRect(
      image,
      board,
      board.shift(lowerEnd - const Offset(0, 104)),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SignPainter old) =>
      image != old.image || idle != old.idle || nudge != old.nudge;
}
