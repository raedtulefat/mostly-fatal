import 'dart:math' as math;
import 'dart:ui' as ui;

/// Slowly settling dust in the reception painting's coordinates.
class ReceptionDust {
  static const bounds = ui.Rect.fromLTRB(224, 100, 1448, 398);

  // Set the room once. Resizing, returning from Settings and changes in the
  // flame must never scatter the dust again.
  static final _motes = _scatter();

  static List<_Mote> _scatter() {
    final random = math.Random(1212);
    final motes = <_Mote>[];

    void scatter(ui.Rect area, int count) {
      for (var i = 0; i < count; i++) {
        final x = area.left + random.nextDouble() * area.width;
        final y = area.top + random.nextDouble() * area.height;
        // Fade out above the sconce, quill, bell or desk.
        final bottom = switch (x) {
          > 543 && < 634 => 252.0,
          >= 634 && < 708 => 296.0,
          > 965 && < 1060 => 330.0,
          _ => area.bottom + 8,
        };
        if (y > bottom) continue;
        if (motes.any((m) => (m.x - x).abs() < 11 && (m.y - y).abs() < 10)) {
          continue;
        }
        motes.add(_Mote(x, y, area.top - 8, bottom, random));
      }
    }

    scatter(const ui.Rect.fromLTRB(558, 160, 776, 354), 63);
    scatter(const ui.Rect.fromLTRB(776, 153, 1100, 358), 58);
    scatter(const ui.Rect.fromLTRB(248, 122, 546, 380), 23);
    scatter(const ui.Rect.fromLTRB(1100, 122, 1424, 380), 20);
    return motes;
  }

  // A tiny soft edge keeps the subpixel movement smooth at phone size.
  final _grain = ui.Paint()
    ..shader = ui.Gradient.radial(
      ui.Offset.zero,
      1,
      const [ui.Color(0xffffedbc), ui.Color(0xceffc06b), ui.Color(0x00ffad47)],
      const [0, .33, 1],
    );
  static final _alpha = List.generate(
    256,
    (i) => ui.Color.fromARGB(i, 255, 255, 255),
  );

  void paint(
    ui.Canvas canvas, {
    required double seconds,
    required double firelight,
  }) {
    for (final m in _motes) {
      // Each grain wanders sideways at two different rates. Its fall eases
      // a little along the way but always continues downwards.
      final t = seconds * m.rate;
      final x =
          m.x +
          m.depth *
              (4.2 * math.sin(1.18 * t + m.a) +
                  1.45 * math.sin(2.59 * t + m.b));
      final fall = seconds * m.speed + m.depth * 1.8 * math.sin(.94 * t + m.b);
      final y = m.top + (m.y - m.top + fall) % (m.bottom - m.top);

      // Hide the return to the top in the unlit ends of each path.
      final edge = (math.min(y - m.top, m.bottom - y) / 16).clamp(0.0, 1.0);
      final fade = edge * edge * (3 - 2 * edge);

      // Recompute direct light as the grain passes the flame.
      final dx = (x - 602) / 183;
      final dy = (y - 224) / 156;
      final direct = (.65 + .52 * firelight) / (1 + dx * dx + dy * dy);
      final angle = .625 + .375 * math.sin(1.45 * t + m.a + m.b);
      final brightness = m.opacity * fade * angle * (m.ambient + direct);
      _grain.color = _alpha[(brightness * 255).round().clamp(0, 255)];
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(m.radius, m.radius * .9);
      canvas.drawCircle(ui.Offset.zero, 1, _grain);
      canvas.restore();
    }
  }
}

class _Mote {
  _Mote(this.x, this.y, this.top, this.bottom, math.Random random)
    : depth = .6 + random.nextDouble(),
      rate = .15 + random.nextDouble() * .21,
      a = random.nextDouble() * 2 * math.pi,
      b = random.nextDouble() * 2 * math.pi {
    final soft = depth > 1.42;
    radius = soft
        ? 2.5 + random.nextDouble() * 1.6
        : 1.16 + random.nextDouble() * 1.32;
    opacity = (.45 + random.nextDouble() * .48) * (soft ? .32 : 1);
    // Larger, nearer grains travel a little faster in the painting.
    speed = .7 + 1.5 * depth + .5 * radius;
    ambient = .08 + .20 / (1 + math.pow((x - 888) / 230, 2));
  }

  final double x, y, top, bottom, depth, rate, a, b;
  late final double radius, opacity, speed, ambient;
}
