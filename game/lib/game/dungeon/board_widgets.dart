import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/menus/card_layers.dart';
import 'package:mostly_fatal/settings/board_floor.dart';

import 'board_actions.dart';
import 'board_layout.dart';
import 'card_stock.dart';
import 'run.dart';

const amber = Color(0xffffce80);
const ivory = Color(0xffffefcf);
const secondaryInk = Color(0xffcdc7bd);
const panel = Color(0xff24262c);
const danger = Color(0xffff9488);

class CardFace extends StatelessWidget {
  const CardFace(this.card, {super.key});
  final DungeonCard card;
  static const width = 512;
  static const overlays = {
    CardOverlay.title,
    CardOverlay.flavour,
    CardOverlay.type,
    CardOverlay.power,
  };

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ExcludeSemantics(
      child: LayeredCard(
        background: card.background,
        frame: card.frame,
        entity: card.asset,
        details: card.details,
        overlays: overlays,
        cacheWidth: width,
      ),
    ),
  );
}

/// Wait only for the surfaces that will turn face up in this deal. The
/// next four are prefetched independently so a slow extra image can't stall it.
Future<void> warmRoom(BuildContext context, DungeonRun run) async {
  final visible = [...run.cards, ?run.weapon];
  final ready = [
    for (final path in {
      boardFloor.value.asset,
      cardBackAsset,
      heartFlagAsset,
      'assets/cards/overlays/crossed_swords.png',
      for (final card in visible) card.details.icon,
    })
      precacheImage(AssetImage(path), context),
    for (final path in {
      for (final c in visible) ...[c.asset, c.background, c.frame],
    })
      precacheImage(
        ResizeImage.resizeIfNeeded(CardFace.width, null, AssetImage(path)),
        context,
      ),
  ];
  for (final c in run.draw.take(4)) {
    precacheImage(AssetImage(c.details.icon), context);
    for (final path in [c.asset, c.background, c.frame]) {
      precacheImage(
        ResizeImage.resizeIfNeeded(CardFace.width, null, AssetImage(path)),
        context,
      );
    }
  }
  await Future.wait(ready);
}

const tableShadow = [
  Shadow(color: Color(0xff0e0601), blurRadius: 4, offset: Offset(0, 2)),
  Shadow(color: Color(0xe0110603), blurRadius: 8),
];
const tableInk = TextStyle(
  fontFamily: 'Crimson Pro',
  fontWeight: FontWeight.w600,
  color: ivory,
  fontSize: 17,
  height: 1.05,
  shadows: tableShadow,
);
const tableTitle = TextStyle(
  fontFamily: 'mostly-fatal',
  color: ivory,
  fontSize: 24,
  height: 1.1,
  shadows: tableShadow,
);

class TableSurface extends StatelessWidget {
  const TableSurface({super.key});

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ValueListenableBuilder<BoardFloor>(
      valueListenable: boardFloor,
      builder: (context, floor, _) {
        final stone = floor == BoardFloor.dungeonStone;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: stone ? const Color(0xff242121) : const Color(0xff391b10),
            image: DecorationImage(
              image: AssetImage(floor.asset),
              fit: BoxFit.cover,
              // Retain a little torchlight on the left in portrait.
              alignment: stone ? const Alignment(-.31, -.32) : Alignment.center,
              filterQuality: FilterQuality.medium,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                radius: 1.04,
                colors: stone
                    ? const [
                        Color(0x380e0b0a),
                        Color(0x480f0c0b),
                        Color(0xab090707),
                      ]
                    : const [
                        Color(0x00000000),
                        Color(0x12160905),
                        Color(0x9a0d0504),
                      ],
                stops: const [0, .48, 1],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class BoardHeader extends StatelessWidget {
  const BoardHeader({
    super.key,
    required this.run,
    required this.healthWidth,
    required this.onMenu,
    required this.practice,
  });
  final DungeonRun run;
  final double healthWidth;
  final VoidCallback onMenu;
  final bool practice;

  @override
  Widget build(BuildContext context) {
    final label = run.isFinalRoom ? 'Last room' : 'Room ${run.number}';
    return Row(
      children: [
        SizedBox(
          width: healthWidth,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: Semantics(
              label:
                  '${run.hp} of 20 health. ${run.healUsed ? "Healing used" : "Healing ready"}.',
              excludeSemantics: true,
              child: Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        heartFlagAsset,
                        width: 27,
                        height: 27,
                        color: const Color(0xffff5346),
                        filterQuality: FilterQuality.medium,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${run.hp}/20 HP',
                        key: const ValueKey('hp'),
                        style: tableTitle.copyWith(fontSize: 22),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 118,
                    height: 9,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xff946337)),
                        color: const Color(0xff26130e),
                        borderRadius: BorderRadius.circular(6),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black54,
                            blurRadius: 3,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: FractionallySizedBox(
                        widthFactor: run.hp / DungeonRun.maxHp,
                        alignment: Alignment.centerLeft,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xffffa965),
                                Color(0xffec3f2c),
                                Color(0xff971727),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (run.healUsed)
                    Text(
                      'Heal used',
                      style: tableInk.copyWith(fontSize: 14, color: amber),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                if (practice)
                  Text(
                    'Practice',
                    style: tableInk.copyWith(color: amber, fontSize: 14),
                  ),
                Text(label, style: tableTitle),
                const SizedBox(height: 3),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < run.limit; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 5),
                        child: Transform.rotate(
                          angle: math.pi / 4,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: const Color(0xffc28d4c),
                              ),
                              color: i < run.played
                                  ? amber
                                  : const Color(0xff2b160c),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(width: 3),
                    Text(
                      '${run.played}/${run.limit} played',
                      style: tableInk.copyWith(
                        fontSize: 15,
                        color: const Color(0xffefd1a2),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        // Balance the HP column so the room is centred over the cards.
        SizedBox(
          width: healthWidth,
          child: Align(
            alignment: Alignment.centerRight,
            child: Material(
              type: MaterialType.transparency,
              child: IconButton(
                key: const ValueKey('game-menu'),
                tooltip: 'Show menu',
                onPressed: onMenu,
                icon: const Icon(Icons.menu, color: Colors.white, size: 32),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class FleeButton extends StatelessWidget {
  const FleeButton({
    super.key,
    required this.run,
    required this.onFlee,
    required this.onBlocked,
  });
  final DungeonRun run;
  final VoidCallback onFlee;
  final ValueChanged<String> onBlocked;

  @override
  Widget build(BuildContext context) {
    final blocked = run.blocked(const Move.flee());
    final button = TextButton(
      key: const ValueKey('flee'),
      onPressed: blocked == null ? onFlee : null,
      style: const ButtonStyle(
        foregroundColor: WidgetStateProperty.fromMap({
          WidgetState.disabled: Color(0xffaaa08f),
          WidgetState.pressed: amber,
          WidgetState.focused: amber,
          WidgetState.hovered: Colors.white,
          WidgetState.any: ivory,
        }),
        backgroundColor: WidgetStatePropertyAll(Colors.transparent),
        overlayColor: WidgetStatePropertyAll(Colors.transparent),
        padding: WidgetStatePropertyAll(EdgeInsets.zero),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        minimumSize: WidgetStatePropertyAll(Size.zero),
      ),
      child: const _TrailBoots(),
    );
    if (blocked == null) return button;
    final hint = reason(blocked, run);
    return Semantics(
      button: true,
      enabled: false,
      label: _fleeLabel,
      hint: hint,
      excludeSemantics: true,
      child: Tooltip(
        message: hint,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onBlocked(hint),
          child: AbsorbPointer(child: button),
        ),
      ),
    );
  }
}

const _fleeRim = Color(0xff1b0e06);
const _fleeLabel = 'Flee';
const _fleeType = TextStyle(
  fontFamily: 'mostly-fatal',
  fontSize: 22,
  height: 1.04,
  letterSpacing: .15,
);

class _TrailBoots extends StatelessWidget {
  const _TrailBoots();

  @override
  Widget build(BuildContext context) {
    final ink = DefaultTextStyle.of(context).style.color ?? ivory;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            key: const ValueKey('flee-prints'),
            size: const Size(68, 39),
            painter: _BootPrints(ink),
          ),
          const SizedBox(height: 1.8),
          const RepaintBoundary(
            child: CustomPaint(
              painter: _FleeWordOutline(),
              child: Text(_fleeLabel, style: _fleeType),
            ),
          ),
        ],
      ),
    );
  }
}

// Stroke the entire word behind the live label so adjacent letters share
// one contour and assistive technology reads a single button.
class _FleeWordOutline extends CustomPainter {
  const _FleeWordOutline();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 4.6
      ..color = _fleeRim;
    final rim = TextPainter(
      text: TextSpan(
        text: _fleeLabel,
        style: _fleeType.copyWith(foreground: stroke),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.scale(size.width / rim.width, size.height / rim.height);
    rim.paint(canvas, const Offset(0, 1));
    rim.paint(canvas, Offset.zero);
    canvas.restore();
    rim.dispose();
  }

  @override
  bool shouldRepaint(_FleeWordOutline oldDelegate) => false;
}

class _BootPrints extends CustomPainter {
  const _BootPrints(this.color);
  final Color color;

  // The heel break and tread nick sit inside a single unbroken sole.
  static final _sole = Path()
    ..moveTo(-6.8, 4)
    ..lineTo(-4.2, 1)
    ..lineTo(-.4, 0)
    ..lineTo(4.3, .9)
    ..lineTo(6.3, 4.3)
    ..lineTo(6.1, 10.8)
    ..lineTo(3.4, 16.4)
    ..lineTo(3.7, 19.4)
    ..lineTo(4.8, 21.6)
    ..lineTo(4, 25)
    ..lineTo(1.6, 26.7)
    ..lineTo(-3, 26)
    ..lineTo(-5.2, 23.6)
    ..lineTo(-5.3, 18.5)
    ..lineTo(-6.5, 13.6)
    ..close();
  static final _lowerEdge = _sole.shift(const Offset(0, .95));
  static final _heel = Path()
    ..moveTo(-6.2, 16.3)
    ..lineTo(4.8, 17.8)
    ..lineTo(4.7, 20.1)
    ..lineTo(-6.4, 18.7)
    ..close();
  static final _nick = Path()
    ..moveTo(-7, 7.6)
    ..lineTo(-3.1, 9.5)
    ..lineTo(-7, 10.2)
    ..close();
  static final _outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4.2
    ..strokeJoin = StrokeJoin.round
    ..color = _fleeRim;
  static final _dark = Paint()..color = _fleeRim;

  @override
  void paint(Canvas canvas, Size size) {
    final face = Paint()..color = color;
    void step(double x, double y, double angle, {bool mirror = false}) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      if (mirror) canvas.scale(-1, 1);
      canvas.translate(0, -13);
      canvas.drawPath(_lowerEdge, _outline);
      canvas.drawPath(_sole, _outline);
      canvas.drawPath(_sole, face);
      canvas.clipPath(_sole);
      canvas.drawPath(_heel, _dark);
      canvas.drawPath(_nick, _dark);
      canvas.restore();
    }

    step(23.9, 16, -.14);
    step(44, 22.8, .12, mirror: true);
  }

  @override
  bool shouldRepaint(_BootPrints oldDelegate) => oldDelegate.color != color;
}

class DrawPile extends StatelessWidget {
  const DrawPile({super.key, required this.layout, required this.count});
  final BoardLayout layout;
  final int count;
  @override
  Widget build(BuildContext context) {
    final deck = layout.deckTop(count);
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned.fromRect(
            rect: deck.rect,
            child: Semantics(
              container: true,
              label: count == 0
                  ? 'Draw pile empty'
                  : 'Draw pile, $count ${count == 1 ? "card" : "cards"} remaining',
              child: count == 0
                  ? const SizedBox.shrink()
                  : CardStock(
                      key: const ValueKey('draw-pile'),
                      pose: deck,
                      stack: count,
                      child: const PrintedBack(),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class HandLabel extends StatelessWidget {
  const HandLabel({super.key, required this.run});
  final DungeonRun run;
  @override
  Widget build(BuildContext context) {
    final weapon = run.weapon;
    if (weapon == null)
      return ExcludeSemantics(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            children: [
              Opacity(
                opacity: .5,
                child: Image.asset(
                  'assets/cards/overlays/crossed_swords.png',
                  width: 46,
                  height: 46,
                  color: const Color(0xffefba7a),
                  filterQuality: FilterQuality.medium,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Drag down to play',
                style: tableInk.copyWith(
                  fontSize: 18,
                  color: const Color(0xffe2bc8d),
                ),
              ),
            ],
          ),
        ),
      );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 108,
        child: Column(
          children: [
            Text(
              weapon.name,
              textAlign: TextAlign.center,
              style: tableTitle.copyWith(fontSize: 20),
            ),
            const Filigree(),
            Text(
              weaponLimit(run),
              textAlign: TextAlign.center,
              style: tableInk.copyWith(
                fontSize: 20,
                color: run.lastKill?.power == 2 ? danger : amber,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Slash extends CustomPainter {
  Slash(this.progress);
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    final t = Curves.easeOut.transform(progress);
    final alpha = (1 - progress * progress).clamp(0.0, 1.0);
    final start = Offset(size.width * .12, size.height * .76);
    final end = Offset(size.width * .90, size.height * .14);
    final from = Offset.lerp(start, end, math.max(0.0, t * 1.8 - .85))!;
    final to = Offset.lerp(start, end, math.min(1.0, t * 2.0))!;
    final paint = Paint()..strokeCap = StrokeCap.round;
    canvas.drawLine(
      from,
      to,
      paint
        ..strokeWidth = 12
        ..color = amber.withValues(alpha: alpha * .4),
    );
    canvas.drawLine(
      from,
      to,
      paint
        ..strokeWidth = 4
        ..color = ivory.withValues(alpha: alpha),
    );
  }

  @override
  bool shouldRepaint(Slash oldDelegate) => progress != oldDelegate.progress;
}
