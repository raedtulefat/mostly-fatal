import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/menus/card_layers.dart';
import 'package:mostly_fatal/settings/board_floor.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_button.dart';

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
      for (final c in visible) ...[c.asset, c.background],
    })
      precacheImage(
        ResizeImage.resizeIfNeeded(CardFace.width, null, AssetImage(path)),
        context,
      ),
  ];
  for (final c in run.draw.take(4)) {
    precacheImage(AssetImage(c.details.icon), context);
    for (final path in [c.asset, c.background]) {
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
    required this.onFlee,
    required this.onMenu,
    required this.onBlocked,
    required this.practice,
  });
  final DungeonRun run;
  final VoidCallback onFlee;
  final VoidCallback onMenu;
  final ValueChanged<String> onBlocked;
  final bool practice;

  @override
  Widget build(BuildContext context) {
    final blocked = run.blocked(const Move.flee());
    final label = run.isFinalRoom ? 'Last room' : 'Room ${run.number}';
    final flee = PixelBorderButton(
      key: const ValueKey('flee'),
      label: 'Flee',
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
      onPressed: blocked == null ? onFlee : null,
    );
    return LayoutBuilder(
      builder: (context, box) => Row(
        children: [
          SizedBox(
            // Balance the two controls on the right on wide tables. On a
            // narrow phone, share the remaining width with the room count.
            width: math.min(122.0, (box.maxWidth - 134) * .52),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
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
          const SizedBox(width: 8),
          SizedBox(
            width: 67,
            child: blocked == null
                ? flee
                : Semantics(
                    button: true,
                    enabled: false,
                    label: 'Flee',
                    hint: reason(blocked, run),
                    excludeSemantics: true,
                    child: Tooltip(
                      message: reason(blocked, run),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onBlocked(reason(blocked, run)),
                        child: AbsorbPointer(child: flee),
                      ),
                    ),
                  ),
          ),
          const SizedBox(width: 5),
          Tooltip(
            message: 'Show menu',
            excludeFromSemantics: true,
            child: PixelBorderButton(
              key: const ValueKey('game-menu'),
              label: 'Show menu',
              icon: Icons.menu,
              padding: const EdgeInsets.all(14),
              onPressed: onMenu,
            ),
          ),
        ],
      ),
    );
  }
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
