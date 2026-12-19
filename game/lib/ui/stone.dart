import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/ui/slab_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum Carving {
  edge('Edge irregularity', 12, 40),
  chips('Corner damage', 25, 100),
  bevel('Bevel depth', 8, 12),
  depth('Stone thickness', 10, 15),
  rough('Surface roughness', 35, 100),
  cracks('Fracture density', 15, 100),
  angular('Angularity', 90, 100),
  variation('Colour variation', 8, 50),
  shadow('Shadow intensity', 45, 100),
  direction('Light direction', 315, 360);

  const Carving(this.label, this.initial, this.limit);
  final String label;
  final int initial, limit;
  String get unit => switch (this) {
    bevel || depth => ' px',
    direction => '°',
    _ => '%',
  };
}

final stone = StoneSettings();

class StoneSettings extends ChangeNotifier {
  static const _defaultSeed = 737861;

  ui.FragmentProgram? program;
  ui.Image? _sheet;
  bool _dynamicSlabs = false;
  bool get dynamicSlabs => _dynamicSlabs;
  final _values = <Carving, int>{};
  final _random = Random();
  int seed = _defaultSeed;
  bool locked = true;
  SharedPreferences? _prefs;
  int operator [](Carving key) => _values[key] ?? key.initial;

  Future<void> load() async {
    try {
      await _loadPreferences();
    } catch (_) {
      // Local storage can be unavailable. Load the playable default slabs.
      _prefs = null;
      _values.clear();
      _dynamicSlabs = false;
      locked = true;
      seed = _defaultSeed;
    }
    await Future.wait([_loadSheet(), _loadProgram()]);
  }

  Future<void> _loadPreferences() async {
    final prefs = _prefs = await SharedPreferences.getInstance();
    for (final k in Carving.values) {
      _values[k] = (prefs.getInt('stone.${k.name}') ?? k.initial).clamp(
        0,
        k.limit,
      );
    }
    final mode = prefs.getBool('stone.dynamicSlabs');
    final lockedSeed = prefs.getInt('stone.seed');
    final referenceSeed = prefs.getInt('stone.referenceSeed');
    _dynamicSlabs = mode ?? false;
    // Older unlocked sessions may have saved only the mode or a reference.
    locked = lockedSeed != null || (referenceSeed == null && mode == null);
    seed = lockedSeed ?? referenceSeed ?? _defaultSeed;
  }

  Future<void> _loadSheet() async {
    try {
      _sheet ??= await SlabTile.load();
    } catch (e) {
      debugPrint('Could not load the pre-rendered slabs: $e');
    }
  }

  Future<void> _loadProgram() async {
    try {
      program ??= await ui.FragmentProgram.fromAsset('shaders/stone.frag');
    } catch (e) {
      debugPrint('Using stone gradient fallback: $e');
    }
  }

  void setDynamicSlabs(bool value) {
    if (_dynamicSlabs == value) return;
    _dynamicSlabs = value;
    _prefs?.setBool('stone.dynamicSlabs', value);
    _saveSeed();
    notifyListeners();
  }

  @override
  void dispose() {
    _sheet?.dispose();
    super.dispose();
  }

  void change(Carving k, int v) {
    _values[k] = v;
    notifyListeners();
  }

  void save(Carving k) => _prefs?.setInt('stone.${k.name}', this[k]);
  void reset() {
    _values.clear();
    for (final k in Carving.values) {
      _prefs?.remove('stone.${k.name}');
    }
    notifyListeners();
  }

  void lock(bool value) {
    locked = value;
    _saveSeed();
    notifyListeners();
  }

  void _saveSeed() {
    if (locked) {
      _prefs?.setInt('stone.seed', seed);
    } else {
      _prefs?.setInt('stone.referenceSeed', seed);
      _prefs?.remove('stone.seed');
    }
  }

  void reroll() {
    if (locked) return;
    seed = _random.nextInt(999999);
    if (!dynamicSlabs) _prefs?.setInt('stone.referenceSeed', seed);
    notifyListeners();
  }

  void beginVisit() {
    if (dynamicSlabs && !locked) seed = _random.nextInt(999999);
  }

  int buttonSeed(String name, {int instance = 0}) {
    var n = seed;
    if (dynamicSlabs && !locked) n ^= instance;
    for (final c in name.codeUnits) {
      n = (n * 31 + c) & 0x7fffffff;
    }
    return n;
  }
}

class StonePainter extends CustomPainter {
  StonePainter(this.seed, this.enabled, this.danger, this.pressed, this.shader)
    : isModal = false;

  StonePainter.modal(this.seed)
    : isModal = true,
      enabled = true,
      danger = false,
      pressed = false,
      shader = null;

  static const modalPadding = EdgeInsets.fromLTRB(16, 16, 16, 24);
  static const disabledFace = Color(0xff514942);
  static int debugGenerations = 0;
  static int debugReferences = 0;
  final bool dynamicSlabs = stone.dynamicSlabs;
  final List<int> values = stone.dynamicSlabs
      ? [for (final k in Carving.values) stone[k]]
      : const [];
  final int seed;
  final bool enabled, danger, pressed, isModal;
  final ui.FragmentShader? shader;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    if (w < 8 || h < 8) return;
    if (!dynamicSlabs) {
      final sheet = stone._sheet;
      if (sheet == null) {
        // A missing asset must never silently enable live generation.
        canvas.drawRect(
          Offset.zero & size,
          Paint()
            ..color = isModal
                ? const Color(0xff101018)
                : !enabled
                ? disabledFace
                : danger
                ? const Color(0xff973e29)
                : const Color(0xffffad47),
        );
        return;
      }
      final tile = isModal
          ? SlabTile.obsidian
          : !enabled
          ? SlabTile.disabled
          : danger
          ? SlabTile.danger
          : w < 96
          ? SlabTile.compact
          : SlabTile.sandstone;
      assert(() {
        debugReferences++;
        return true;
      }());
      tile.draw(canvas, sheet, seed, pressed, size);
      return;
    }
    assert(() {
      debugGenerations++;
      return true;
    }());
    final rng = Random(seed);
    double rand() => rng.nextDouble();
    double setting(Carving k) => values[k.index].toDouble();
    final scale = min(1.0, min(w / 72, h / 48));
    final depth = setting(Carving.depth) * .64 * scale;
    final bevel = setting(Carving.bevel) * .67 * scale;
    final angular = setting(Carving.angular) / 100;
    final chamfer = setting(Carving.chips) * .08;
    final rough = setting(Carving.edge) * .065 * scale;
    final bottom = h - 2 - depth;
    final drop = pressed ? 2.0 : 0.0;
    final extrusion = max(0.0, depth - drop * .6);
    final top = 1.5;
    final outer = <Offset>[], inner = <Offset>[];
    // Walk clockwise. Vary the two ridges independently but keep their
    // vertex counts and order identical at every layout width.
    final segments = w < 96 ? 4 : 19;
    double step(int i) =>
        (i + (i == 0 || i == segments ? 0 : (rand() - .5) * .65)) / segments;

    void edge(bool upper) {
      final y = upper ? top : bottom;
      final sign = upper ? 1.0 : -1.0;
      final start = (6 + rand() * chamfer * 2) * scale;
      final end = (6 + rand() * chamfer * 2) * scale;
      // Reserve space for the thickest bevel along each panel edge.
      var cutLimit = (bottom - top) * .15;
      if (isModal) {
        final space = upper
            ? modalPadding.top - top - bevel * .50
            : modalPadding.bottom - 2 - depth - bevel * 1.12;
        cutLimit = min(cutLimit, min(8.0, space));
      }
      for (var i = 0; i <= segments; i++) {
        final t = step(i);
        final x = start + (w - start - end) * t;
        final cut = rand() < .18 ? 1.0 : 0.0;
        final dy = min(cutLimit, (rand() * 2.9 + cut * chamfer * .8) * rough);
        final pos = Offset(upper ? x : w - x, y + dy * sign);
        outer.add(pos);
        final thickness = upper ? .18 + rand() * .32 : .52 + rand() * .60;
        inner.add(pos + Offset((.5 - t) * bevel, sign * bevel * thickness));
      }
      void side(double t) {
        final x = (1 + rand() * (chamfer + 1)) * scale;
        final pos = Offset(
          upper ? w - x : x,
          top + (bottom - top) * (upper ? t : 1 - t),
        );
        outer.add(pos);
        final inset = bevel * (.7 + rand() * .52);
        final width = isModal ? min(inset, modalPadding.left - x - 1) : inset;
        inner.add(pos + Offset(-sign * width, 0));
      }

      if (isModal) {
        // A tall panel needs short corner cuts and more facets between them.
        final corner = min(.18, (9 + chamfer) / (bottom - top));
        for (var i = 0; i <= segments; i++) {
          side(corner + (1 - 2 * corner) * step(i));
        }
      } else {
        for (final t in const [.22, .52, .80]) {
          side(t);
        }
      }
    }

    edge(true);
    final lowerStart = outer.length;
    edge(false);
    final rim = Path()..addPolygon(outer, true);
    final paint = Paint();
    final sandstone = enabled && !danger && !isModal;
    final face = isModal
        ? const Color(0xff474656)
        : !enabled
        ? disabledFace
        : danger
        ? const Color(0xff973e29)
        : const Color(0xffffad47);
    final highlight = isModal
        ? const Color(0xffdce4ff)
        : sandstone
        ? const Color(0xfffff1b0)
        : const Color(0xffffedbc);
    final shadow = isModal
        ? const Color(0xff080810)
        : sandstone
        ? const Color(0xff4a1a06)
        : const Color(0xff190e0a);
    final light = setting(Carving.direction) * pi / 180;
    final sun = Offset(sin(light), -cos(light));
    Color tone(double value) {
      if (sandstone) {
        // Warm bounce light on the lip, deep red earth below the ridge.
        if (value <= .52) {
          return Color.lerp(
            shadow,
            const Color(0xffa4490e),
            ((value - .28) / .24).clamp(0, 1),
          )!;
        }
        if (value < 1) {
          return Color.lerp(
            const Color(0xffa4490e),
            face,
            (value - .52) / .48,
          )!;
        }
        return Color.lerp(face, highlight, ((value - 1) * 1.65).clamp(0, 1))!;
      }
      return Color.lerp(
        face,
        value > 1 ? highlight : shadow,
        (value - 1).abs().clamp(0, 1),
      )!;
    }

    canvas.save();
    canvas.translate(0, drop);
    final base = rim.shift(Offset(0, extrusion));
    canvas.drawShadow(
      base,
      Colors.black.withValues(alpha: setting(Carving.shadow) / 100),
      4,
      false,
    );
    // Use one continuous shadow under the carved silhouette.
    canvas.drawPath(base, paint..color = tone(.39));
    canvas.drawPath(rim, paint..color = tone(.75));
    void facet(List<Offset> points, double v) {
      canvas.drawPath(Path()..addPolygon(points, true), paint..color = tone(v));
    }

    // Carve a crisp ridge independently of the silhouette. A separate seed
    // keeps the face, fractures and corners unchanged as the depth varies.
    final end = lowerStart + segments + 1;
    final ridge = Random(seed ^ 0x52494447);
    final seam = <Offset>[];
    var slope = ridge.nextDouble() * 2 - 1;
    for (var i = lowerStart; i < end; i++) {
      if (i > lowerStart) {
        slope = slope * .38 + (ridge.nextDouble() * 2 - 1) * .62;
      }
      final gap = outer[i].dy - inner[i].dy;
      final amplitude = min(gap, extrusion) * min(1.0, rough);
      seam.add(outer[i].translate(0, slope * amplitude));
    }
    final lip = inner.sublist(lowerStart, end).reversed;
    facet([
      for (final point in outer.getRange(lowerStart, end))
        point.translate(0, extrusion),
      ...lip,
    ], .39);
    facet([...seam, ...lip], .62 + sun.dy * .16);

    // One continuous highlight follows the uneven upper ridge.
    facet([
      ...outer.take(segments + 1),
      ...inner.sublist(0, segments + 1).reversed,
    ], 1.32 - sun.dy * .25);

    for (var i = 0; i < outer.length; i++) {
      if (i >= lowerStart && i < end - 1) continue;
      // Keep side facets and cracks stable for previously locked seeds.
      final shade = rand();
      final split = rand();
      if (i < segments) continue;
      final j = (i + 1) % outer.length;
      final a = outer[i], b = outer[j], c = inner[j], d = inner[i];
      final v = b - a;
      final brightness =
          (v.dy * sun.dx - v.dx * sun.dy) / max(.001, v.distance);
      final lit = .90 + brightness * .55 + (shade - .5) * angular * .48;
      facet([a, b, c, d], lit);
      facet([a, c, d], lit + (split - .5) * angular * .83);
      if (brightness > .3)
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color = tone(lit + .22)
            ..strokeWidth = .9,
        );
    }
    final surface = Path()..addPolygon(inner, true);
    if (isModal) {
      // A shallow reflection across black glass, with a sharp break near the
      // lit corner. Keep the centre dark behind the controls.
      final centre = size.center(Offset.zero);
      final reach = sun * ((sun.dx.abs() * w + sun.dy.abs() * h) / 2);
      paint.shader = ui.Gradient.linear(
        centre + reach,
        centre - reach,
        const [
          Color(0xff242431),
          Color(0xff191923),
          Color(0xff13131c),
          Color(0xff0e0e15),
          Color(0xff0a0a10),
          Color(0xff161520),
        ],
        const [0, .16, .16, .48, .87, 1],
      );
      canvas.drawPath(surface, paint..color = Colors.white);
      canvas.restore();
      return;
    }
    final grain = shader;
    if (grain != null) {
      final uniforms = [
        w,
        h,
        (seed % 997) * .13,
        setting(Carving.rough) / 100,
        setting(Carving.variation) / 100,
        face.r,
        face.g,
        face.b,
        sun.dx,
        sun.dy,
        sandstone ? 1.0 : 0.0,
      ];
      for (var i = 0; i < uniforms.length; i++) {
        grain.setFloat(i, uniforms[i]);
      }
      paint.shader = grain;
    } else {
      paint.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [tone(1.2), face, tone(.75)],
      ).createShader(Offset.zero & size);
    }
    canvas.drawPath(surface, paint..color = Colors.white);
    canvas.clipPath(rim);
    // Keep fractures near the ends, clear of the label.
    for (var i = 0; i < (setting(Carving.cracks) / 12).round(); i++) {
      final side = rand() < .5 ? 1.0 : -1.0;
      var p = Offset(side > 0 ? 0 : w, top + rand() * (bottom - top));
      final slope = rand() - .5;
      for (var j = 0; j < 6; j++) {
        final q =
            p +
            Offset(
              side * w * (.009 + rand() * .019),
              (slope + rand() - .5) * h * .12,
            );
        canvas.drawLine(
          p,
          q,
          Paint()
            ..color = tone(.3).withValues(alpha: .76)
            ..strokeWidth = (6 - j) * .22,
        );
        p = q;
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(StonePainter old) =>
      old.dynamicSlabs != dynamicSlabs ||
      old.seed != seed ||
      old.isModal != isModal ||
      old.enabled != enabled ||
      old.danger != danger ||
      old.pressed != pressed ||
      old.shader != shader ||
      (dynamicSlabs &&
          Carving.values.any((k) => values[k.index] != old.values[k.index]));
}
