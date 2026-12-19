import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/game/dungeon/deck.dart';
import 'package:mostly_fatal/menus/card_lighting.dart';
export 'package:mostly_fatal/game/dungeon/deck.dart';

const displayFonts = {
  'Skranji': FontWeight.w700,
  'Grenze': FontWeight.w800,
  'Rakkas': FontWeight.w400,
  'Eczar': FontWeight.w800,
  'Tagesschrift': FontWeight.w400,
  'Spicy Rice': FontWeight.w400,
  'Fraunces': FontWeight.w900,
  'Fruktur': FontWeight.w400,
  'Caprasimo': FontWeight.w400,
  'BioRhyme': FontWeight.w800,
  'Marhey': FontWeight.w700,
  'Mirza': FontWeight.w700,
  'Aref Ruqaa': FontWeight.w700,
  'El Messiri': FontWeight.w700,
  'Kufam': FontWeight.w900,
};

const titleFonts = {'mostly-fatal': FontWeight.w400, ...displayFonts};

const flavourFonts = {
  'Spectral': FontWeight.w600,
  'EB Garamond': FontWeight.w600,
  'Cormorant Garamond': FontWeight.w700,
  'Lora': FontWeight.w600,
  'Gentium Book Plus': FontWeight.w700,
  'Cardo': FontWeight.w700,
  'Libre Baskerville': FontWeight.w600,
  'Crimson Pro': FontWeight.w600,
  'Lusitana': FontWeight.w700,
  'IM Fell English': FontWeight.w400,
};

enum CardOverlay {
  title('Title'),
  flavour('Flavour text'),
  type('Type flag'),
  power('Power flag');

  const CardOverlay(this.label);
  final String label;
}

Map<String, FontWeight> fontsFor(CardOverlay part) => switch (part) {
  CardOverlay.title || CardOverlay.power => titleFonts,
  CardOverlay.flavour => flavourFonts,
  CardOverlay.type => const {},
};

const defaultCardSizes = <CardOverlay, double>{
  CardOverlay.title: 110,
  CardOverlay.flavour: 53,
  CardOverlay.power: 110,
  CardOverlay.type: 96,
};

const defaultCardFonts = {
  CardOverlay.title: 'mostly-fatal',
  CardOverlay.flavour: 'Crimson Pro',
  CardOverlay.power: 'mostly-fatal',
};

const _ivory = Color(0xffffe6b8);

class LayeredCard extends StatelessWidget {
  const LayeredCard({
    super.key,
    required this.background,
    this.entity,
    required this.overlays,
    required this.details,
    this.fonts = defaultCardFonts,
    this.sizes = defaultCardSizes,
    this.cacheWidth,
  });
  final int? cacheWidth;
  final String background;
  final String? entity;
  final Set<CardOverlay> overlays;
  final CardDetails details;
  final Map<CardOverlay, String> fonts;
  final Map<CardOverlay, double> sizes;

  Color get _ink => switch (background) {
    weaponsBackground || healthBackground => _ivory,
    _ => const Color(0xff321504),
  };

  @override
  Widget build(BuildContext context) {
    final flag = details.typeFlagFor(background, entity);
    // Keep the flags and lettering in the original artwork's coordinate space.
    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: 1024,
        height: 1536,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CardArtImage(
              background,
              cacheWidth: cacheWidth,
              imageKey: const ValueKey('card-preview'),
            ),
            if (entity != null)
              CardEntityArt(
                key: const ValueKey('entity-preview'),
                asset: entity!,
                cacheWidth: cacheWidth,
              ),
            if (flag != null && overlays.contains(CardOverlay.type))
              Positioned(
                left: 121 - sizes[CardOverlay.type]! / 2,
                top: 130 - sizes[CardOverlay.type]! / 2,
                width: sizes[CardOverlay.type]!,
                height: sizes[CardOverlay.type]!,
                child: Image.asset(flag.asset, semanticLabel: flag.category),
              ),
            if (overlays.contains(CardOverlay.power))
              Positioned(
                left: 844,
                top: 52,
                width: 118,
                height: 154,
                child: _inscription(CardOverlay.power, '${details.power}'),
              ),
            if (overlays.contains(CardOverlay.title) ||
                overlays.contains(CardOverlay.flavour))
              Positioned(
                left: 78,
                top: 1152,
                width: 868,
                height: 346,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Visibility(
                      visible: overlays.contains(CardOverlay.title),
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: _inscription(CardOverlay.title, details.title),
                    ),
                    CustomPaint(
                      key: const ValueKey('slab-divider'),
                      size: const Size(796, 52),
                      painter: SlabDivider(_ink),
                    ),
                    Flexible(
                      child: Visibility(
                        visible: overlays.contains(CardOverlay.flavour),
                        maintainSize: true,
                        maintainAnimation: true,
                        maintainState: true,
                        child: ListenableBuilder(
                          listenable: PaintingBinding.instance.systemFonts,
                          builder: (context, _) => _caption(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _caption() {
    final family = fonts[CardOverlay.flavour];
    final style = TextStyle(
      inherit: false,
      color: _ink,
      fontFamily: family,
      fontWeight: flavourFonts[family],
      fontSize: sizes[CardOverlay.flavour]!,
      height: 1.02,
    );
    // Wrap at the slab width. When a third line would be needed, find the
    // smallest two-line box and fit it into the remaining space as a unit.
    final measure = TextPainter(
      text: TextSpan(text: details.flavour, style: style),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: 2,
    )..layout(maxWidth: 868);
    double width = 868;
    // Balance two-line Health captions to avoid a lone word on the last line.
    final balance =
        details.icon == heartFlagAsset && measure.maxIntrinsicWidth > width;
    if (measure.didExceedMaxLines || balance) {
      var low = measure.didExceedMaxLines ? width : 0.0;
      var high = measure.didExceedMaxLines
          ? measure.maxIntrinsicWidth.ceilToDouble() + 1
          : width;
      while (high - low > 1) {
        final mid = ((low + high) / 2).floorToDouble();
        measure.layout(maxWidth: mid);
        if (measure.didExceedMaxLines) {
          low = mid;
        } else {
          high = mid;
        }
      }
      width = high + 1;
    }
    measure.dispose();
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: width,
        child: Text(
          details.flavour,
          semanticsLabel: details.flavour,
          style: style,
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          maxLines: 2,
          softWrap: true,
          textScaler: TextScaler.noScaling,
        ),
      ),
    );
  }

  Widget _inscription(CardOverlay part, String value) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      value,
      maxLines: 1,
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        color: part == CardOverlay.power ? _ivory : _ink,
        fontFamily: fonts[part],
        fontWeight: fontsFor(part)[fonts[part]],
        fontSize: sizes[part],
        height: 1,
      ),
    ),
  );
}

class SlabDivider extends CustomPainter {
  const SlabDivider(this.ink);

  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final half = size.width / 2;
    canvas.translate(half, size.height / 2);
    final path = Path()
      ..moveTo(0, -20)
      ..lineTo(15, 0)
      ..lineTo(0, 20)
      ..lineTo(-15, 0)
      ..close();
    for (final sign in [-1.0, 1.0]) {
      path
        ..moveTo(sign * 32, 0)
        ..lineTo(sign * 42, -4.5)
        ..quadraticBezierTo(sign * 250, -4.5, sign * half, 0)
        ..quadraticBezierTo(sign * 250, 4.5, sign * 42, 4.5)
        ..close();
    }
    canvas.drawPath(
      path.shift(const Offset(0, 2)),
      Paint()
        ..color = ink == _ivory
            ? const Color(0x80000000)
            : const Color(0x80ffda8e),
    );
    canvas.drawPath(path, Paint()..color = ink);
  }

  @override
  bool shouldRepaint(SlabDivider oldDelegate) => ink != oldDelegate.ink;
}

/// Match the approved flat crimson in the full preview and the gallery.
/// The generated painting underneath has small variations in its reds.
class _HealthFrame extends CustomPainter {
  const _HealthFrame();

  static final _crimson = Paint()..color = const Color(0xffb32626);
  static final _frame = Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(const Rect.fromLTWH(0, 0, 1024, 1536))
    ..addRect(const Rect.fromLTRB(23, 22, 1000, 1514))
    ..moveTo(33, 35)
    ..lineTo(209, 35)
    ..lineTo(197, 49)
    ..lineTo(189, 49)
    ..lineTo(189, 274)
    ..lineTo(120, 213)
    ..lineTo(51, 274)
    ..lineTo(51, 49)
    ..lineTo(44, 49)
    ..close()
    ..moveTo(814, 35)
    ..lineTo(989, 35)
    ..lineTo(978, 49)
    ..lineTo(971, 49)
    ..lineTo(971, 274)
    ..lineTo(903, 213)
    ..lineTo(834, 274)
    ..lineTo(834, 49)
    ..lineTo(826, 49)
    ..close();

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(_frame, _crimson);

  @override
  bool shouldRepaint(_HealthFrame oldDelegate) => false;
}

/// Apply framing in source pixels so the preview and thumbnails stay in sync.
class CardArtImage extends StatelessWidget {
  const CardArtImage(
    this.asset, {
    super.key,
    this.imageKey,
    this.cacheWidth,
    this.excludeFromSemantics = false,
    this.onFloor = false,
    this.alignment = Alignment.center,
  });

  final String asset;
  final Key? imageKey;
  final int? cacheWidth;
  final bool excludeFromSemantics;
  final bool onFloor;
  final Alignment alignment;

  ({double scale, double panY})? get _framing {
    if (isWeaponAsset(asset)) return (scale: 0.70, panY: 0.0);
    final base = cardDetails[asset]?.framing;
    if (!isHealthAsset(asset)) return base;

    // Keep 30% of the drop that would anchor the scaled items to the paving.
    const factor = 0.60;
    const groundFromCentre = 1340.0 - 1536 / 2;
    const sharedPanY = groundFromCentre * (1 - factor) * 0.30;
    return (
      scale: (base?.scale ?? 1.0) * factor,
      panY: (base?.panY ?? 0.0) * factor + sharedPanY,
    );
  }

  @override
  Widget build(BuildContext context) {
    final lighting = cardLighting(asset, onFloor: onFloor);
    Widget image = Image.asset(
      asset,
      key: imageKey,
      cacheWidth: cacheWidth,
      frameBuilder: lighting,
      excludeFromSemantics: excludeFromSemantics || lighting != null,
      fit: BoxFit.contain,
      alignment: alignment,
    );
    if (lighting != null && !excludeFromSemantics) {
      image = Semantics(image: true, child: image);
    }
    if (asset == healthBackground) {
      return FittedBox(
        child: SizedBox(
          width: 1024,
          height: 1536,
          child: CustomPaint(
            foregroundPainter: const _HealthFrame(),
            child: image,
          ),
        ),
      );
    }
    final framing = _framing;
    if (framing == null) return image;

    return FittedBox(
      alignment: alignment,
      child: SizedBox(
        width: 1024,
        height: 1536,
        child: Transform.translate(
          offset: Offset(0, framing.panY),
          child: Transform.scale(scale: framing.scale, child: image),
        ),
      ),
    );
  }
}

/// Preserve the entire transparent canvas for every card illustration.
class CardEntityArt extends StatelessWidget {
  const CardEntityArt({super.key, required this.asset, this.cacheWidth});
  final int? cacheWidth;
  final String asset;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: 1024,
        height: 1110,
        child: CardArtImage(
          asset,
          key: ValueKey('entity-asset-$asset'),
          cacheWidth: cacheWidth,
          onFloor: true,
          alignment: Alignment.bottomCenter,
        ),
      ),
    );
  }
}
