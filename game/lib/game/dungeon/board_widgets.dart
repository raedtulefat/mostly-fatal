import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/menus/card_layers.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_button.dart';

import 'board_actions.dart';
import 'run.dart';

const amber = Color(0xffffce80);
const ivory = Color(0xffffefcf);
const secondaryInk = Color(0xffcdc7bd);
const panel = Color(0xff24262c);
const danger = Color(0xffff9488);

class CardFace extends StatelessWidget {
  const CardFace(this.card, {super.key, this.large = false});
  final DungeonCard card;
  final bool large;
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
        cacheWidth: large ? null : width,
      ),
    ),
  );
}

/// Load the visible art and at most one room ahead. Each card uses the same
/// cache keys as CardFace. The inspection view uses the original resolution.
void warmRoom(BuildContext context, DungeonRun run) {
  final assets = <String>{};
  final cards = [...run.cards, ...run.draw.take(4), ?run.weapon];
  for (final card in cards) {
    assets.addAll([card.asset, card.background]);
  }
  for (final path in assets) {
    precacheImage(
      ResizeImage.resizeIfNeeded(CardFace.width, null, AssetImage(path)),
      context,
    );
  }
  for (final icon in cards.map((c) => c.details.icon).toSet()) {
    precacheImage(AssetImage(icon), context);
  }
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
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      onPressed: blocked == null ? onFlee : null,
    );
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  practice ? 'Practice' : label,
                  style: const TextStyle(
                    color: ivory,
                    fontFamily: 'mostly-fatal',
                    fontSize: 25,
                    height: 1.05,
                  ),
                ),
                Text(
                  practice ? label : '${run.draw.length} in deck',
                  style: const TextStyle(
                    color: secondaryInk,
                    fontSize: 14,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          flex: 5,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                children: [
                  Text(
                    '${run.played}/${run.limit} played',
                    style: const TextStyle(
                      color: ivory,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int i = 0; i < run.limit; i++)
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          width: 21,
                          height: 5,
                          decoration: BoxDecoration(
                            color: i < run.played
                                ? amber
                                : const Color(0xff58555a),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 74,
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
            padding: const EdgeInsets.all(12),
            onPressed: onMenu,
          ),
        ),
      ],
    );
  }
}

class DockTile extends StatelessWidget {
  const DockTile({super.key, required this.spot, required this.run});
  final Spot spot;
  final DungeonRun run;

  @override
  Widget build(BuildContext context) {
    final equipped = spot == Spot.weapon ? run.weapon : null;
    final (label, detail, icon, colour) = switch (spot) {
      Spot.health => (
        '${math.max(0, run.hp)}/20 HP',
        run.healUsed ? 'Heal used' : 'Heal ready',
        Icons.favorite,
        run.healUsed ? secondaryInk : danger,
      ),
      Spot.hands => (
        'Bare hands',
        'Full damage',
        Icons.back_hand_outlined,
        ivory,
      ),
      _ => (
        equipped == null ? 'Weapon' : '${equipped.name} · ${equipped.power}',
        equipped == null ? 'Equip here' : weaponLimit(run),
        Icons.shield_outlined,
        amber,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xff5a5351)),
        borderRadius: BorderRadius.circular(10),
        color: panel,
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final small = box.maxHeight < 100;
          // Keep the name, power and next eligible target readable on wide
          // phones. Only lay the art beside the label when both have room.
          final horizontal = equipped != null && box.maxWidth >= 200;
          final padding = small ? 4.0 : 6.0;
          final imageHeight = math.max(
            20.0,
            horizontal
                ? math.min(
                    box.maxHeight - 2 * padding,
                    (box.maxWidth - 140) * 1.5,
                  )
                : box.maxHeight - 45,
          );
          final art = equipped == null
              ? Icon(icon, color: colour, size: small ? 22 : 30)
              : SizedBox(
                  height: imageHeight,
                  width: imageHeight / 1.5,
                  child: CardFace(equipped),
                );
          final caption = FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  style: const TextStyle(
                    color: ivory,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  maxLines: 1,
                  style: TextStyle(
                    color: colour,
                    fontSize: 13,
                    height: 1.1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
          return Padding(
            padding: EdgeInsets.all(padding),
            child: horizontal
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      art,
                      const SizedBox(width: 6),
                      Flexible(child: caption),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(child: art),
                      SizedBox(height: small ? 2 : 5),
                      caption,
                      if (spot == Spot.health && !small)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(7, 9, 7, 0),
                          child: LinearProgressIndicator(
                            value: run.hp.clamp(0, 20) / 20.0,
                            minHeight: 5,
                            color: danger,
                            backgroundColor: const Color(0xff50353b),
                          ),
                        ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}

class EmptySlot extends StatelessWidget {
  const EmptySlot({super.key});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border.all(color: const Color(0xff403c39)),
      color: const Color(0x33000000),
      borderRadius: BorderRadius.circular(6),
    ),
    child: const Center(
      child: Icon(Icons.check, color: Color(0xff655d52), size: 28),
    ),
  );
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
