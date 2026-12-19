import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_button.dart';

import 'board_actions.dart';
import 'board_widgets.dart';
import 'deck.dart';
import 'run.dart';
import 'session.dart';

Future<bool> canStartNewRun(
  BuildContext context,
  DungeonSession session,
) async {
  await session.load();
  if (!context.mounted) return false;
  final problem = session.loadProblem;
  if (!session.canContinue && problem == null) return true;
  final (title, warning) = switch (problem) {
    LoadProblem.unavailable => (
      'Local storage unavailable',
      'Progress may be lost when you close the game. If saving becomes available, this run will replace any previous save.',
    ),
    LoadProblem.damaged => (
      'Replace unreadable save?',
      'This saved run could not be loaded. Starting again will replace it.',
    ),
    null => (
      'Start a new run?',
      'Your current run and its progress will be lost.',
    ),
  };
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(warning),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(problem != null ? 'Cancel' : 'Keep current run'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Start new run'),
            ),
          ],
        ),
      ) ??
      false;
}

Future<Move?> inspectCard(BuildContext context, DungeonRun run, Spot source) {
  final card = source.card(run)!;
  return showDialog<Move>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(12),
      backgroundColor: panel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 700),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: LayoutBuilder(
            builder: (context, box) {
              final horizontal =
                  box.maxWidth > box.maxHeight * .96 && box.maxWidth >= 435;
              final maxArt = horizontal
                  ? box.maxHeight
                  : math.min(box.maxHeight * .49, 350.0);
              final art = SizedBox(
                width: math.min(
                  maxArt / 1.5,
                  horizontal ? box.maxWidth * .40 : box.maxWidth,
                ),
                height: maxArt,
                child: CardFace(card, large: true),
              );
              final actions = SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${card.name} · ${card.power}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'mostly-fatal',
                        fontSize: 23,
                        color: ivory,
                      ),
                    ),
                    Text(
                      card.details.flavour,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Crimson Pro',
                        fontSize: 17,
                        color: secondaryInk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (source == Spot.weapon)
                      Text(
                        'Equipped · ${weaponLimit(run)}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: amber),
                      ),
                    for (final move in source.choices(run))
                      if (!(move.kind == MoveKind.attack && run.weapon == null))
                        _PlayChoice(move, run, source),
                    if (source == Spot.weapon &&
                        !run.cards.any((c) => c.kind == Encounter.monster))
                      const Text(
                        'There are no monsters in this room.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: ivory),
                      ),
                    TextButton(
                      key: const ValueKey('close-inspection'),
                      style: TextButton.styleFrom(
                        foregroundColor: ivory,
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              );
              if (horizontal)
                return Row(
                  children: [
                    art,
                    const SizedBox(width: 18),
                    Expanded(child: actions),
                  ],
                );
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  art,
                  const SizedBox(height: 12),
                  Flexible(child: actions),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _PlayChoice extends StatelessWidget {
  const _PlayChoice(this.move, this.run, this.source);
  final Move move;
  final DungeonRun run;
  final Spot source;
  @override
  Widget build(BuildContext context) {
    final blocked = run.blocked(move);
    final label = switch (move.kind) {
      MoveKind.equip => 'Equip',
      MoveKind.heal => run.healUsed ? 'Discard' : 'Use',
      MoveKind.barehanded => 'Fight barehanded',
      MoveKind.attack =>
        source == Spot.weapon
            ? 'Attack ${move.target!.name}'
            : 'Use ${run.weapon!.name}',
      MoveKind.equipAndAttack => 'Equip and attack ${move.target!.name}',
      MoveKind.flee => 'Flee',
    };
    final fatal = blocked == null && run.hp + run.hpChange(move) <= 0;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: OutlinedButton(
        key: ValueKey('action-${move.kind.name}-${move.target?.name}'),
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
          minimumSize: const Size(48, 54),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          foregroundColor: fatal ? danger : amber,
          disabledForegroundColor: secondaryInk,
          side: BorderSide(
            color: blocked != null
                ? Colors.white24
                : fatal
                ? danger
                : amber,
          ),
        ),
        onPressed: blocked == null ? () => Navigator.pop(context, move) : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              preview(run, move),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class RunResult extends StatelessWidget {
  const RunResult({
    super.key,
    required this.run,
    required this.onRestart,
    required this.onMenu,
    this.onRetrySave,
  });
  final VoidCallback? onRetrySave;
  final DungeonRun run;
  final VoidCallback onRestart;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final title = switch (run.outcome) {
      Outcome.bonusVictory => 'Bonus victory',
      Outcome.victory => 'Victory',
      Outcome.defeat => 'Defeat',
      _ => throw StateError('A run in progress has no result.'),
    };
    final line = run.won
        ? 'You cleared all 44 cards.'
        : '${run.lastCard!.name} ended your run.';
    final calculation = run.won
        ? (run.bonus > 0
              ? '${run.hp} HP + ${run.bonus} bonus for ${run.lastCard!.name}'
              : '${run.hp} HP remaining')
        : '${run.hp} HP − ${run.monsterPenalty} remaining monster power';
    return ColoredBox(
      color: const Color(0xff131417),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 410),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'mostly-fatal',
                        fontSize: 36,
                        color: run.won ? amber : danger,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    line,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 18, color: ivory),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Score ${run.score}',
                    style: const TextStyle(
                      color: ivory,
                      fontSize: 27,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    calculation,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: secondaryInk),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Rooms cleared ${run.cleared}  ·  Fled ${run.flees}  ·  Cards ${run.resolved}/44',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: secondaryInk),
                  ),
                  if (onRetrySave != null)
                    TextButton(
                      onPressed: onRetrySave,
                      child: const Text(
                        'Couldn’t clear the old save. Tap to retry.',
                        style: TextStyle(color: danger),
                      ),
                    ),
                  const SizedBox(height: 24),
                  PixelBorderButton(
                    key: const ValueKey('play-again'),
                    label: 'Play again',
                    onPressed: onRestart,
                  ),
                  const SizedBox(height: 8),
                  PixelBorderButton(
                    key: const ValueKey('result-menu'),
                    label: 'Main menu',
                    onPressed: onMenu,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showFieldGuide(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: const Text('How to play'),
    content: const SingleChildScrollView(
      child: Text(
        'Survive all 44 cards. Clear three cards in any order. The fourth stays for the next room. Face both cards in the last room.\n\n'
        'Tap a card to read it and choose an action. Drag it to a lit target to play directly. Release outside a target to cancel.\n\n'
        'Weapon · Drag to the weapon slot to equip or replace. Drag a new weapon straight to a monster to spend two moves.\n\n'
        'Combat · Drag your equipped weapon onto a monster or the monster onto your weapon. This costs one move. Weapon power reduces damage, down to zero. Each kill with that weapon must be weaker than the previous one.\n\n'
        'Bare hands · Drag a monster here to take its full damage and preserve your weapon.\n\n'
        'Health · Drag a heart card to your HP. Only the first per room can heal you, up to 20 HP. A second item is discarded.\n\n'
        'Flee · Before your first move, put all four cards under the deck. You cannot flee twice in a row or in the last room.\n\n'
        'At 0 HP or below you lose. Subtract the power of all unfought monsters from your final HP. Survive and score your remaining HP. Finish at 20 HP with your first health item in the last room to add its power.',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Close'),
      ),
    ],
  ),
);
