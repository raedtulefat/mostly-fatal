import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/ui/menu_column.dart';
import 'package:mostly_fatal/ui/modal.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_button.dart';

import 'board_widgets.dart';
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
  return await showGameModal<bool>(
        context: context,
        title: title,
        builder: (dialog) => SingleChildScrollView(
          child: MenuColumn(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                child: Text(
                  warning,
                  textAlign: TextAlign.center,
                  style: modalCopy,
                ),
              ),
              PixelBorderButton(
                label: problem == null ? 'Keep current run' : 'Cancel',
                onPressed: () => Navigator.pop(dialog, false),
              ),
              PixelBorderButton(
                label: 'Start new run',
                onPressed: () => Navigator.pop(dialog, true),
              ),
            ],
          ),
        ),
      ) ??
      false;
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

    return TableResult(
      title: title,
      children: [
        Text(line, textAlign: TextAlign.center, style: modalCopy),
        Text(
          'Score ${run.score}',
          textAlign: TextAlign.center,
          style: tableTitle.copyWith(
            fontSize: 30,
            color: run.won ? amber : danger,
          ),
        ),
        Text(calculation, textAlign: TextAlign.center, style: tableInk),
        Text(
          'Rooms cleared ${run.cleared}  ·  Fled ${run.flees}  ·  Cards ${run.resolved}/44',
          textAlign: TextAlign.center,
          style: tableInk.copyWith(color: secondaryInk),
        ),
        if (onRetrySave != null)
          TextButton(
            onPressed: onRetrySave,
            child: Text(
              'Couldn’t clear the old save. Tap to retry.',
              textAlign: TextAlign.center,
              style: tableInk.copyWith(color: danger),
            ),
          ),
        PixelBorderButton(
          key: const ValueKey('play-again'),
          label: 'Play again',
          onPressed: onRestart,
        ),
        PixelBorderButton(
          key: const ValueKey('result-menu'),
          label: 'Main menu',
          onPressed: onMenu,
        ),
      ],
    );
  }
}

/// Results stay on the table and require a choice, even on a short screen.
class TableResult extends StatelessWidget {
  const TableResult({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const TableSurface(),
      const ColoredBox(color: Colors.black26),
      SafeArea(
        minimum: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Semantics(
              liveRegion: true,
              child: StonePanel(
                title: title,
                child: SingleChildScrollView(
                  child: MenuColumn(children: children),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

Future<void> showFieldGuide(BuildContext context) => showGameModal<void>(
  context: context,
  title: 'How to play',
  maxWidth: 540,
  builder: (dialog) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Flexible(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Rule(
                'The room',
                'Survive all 44 cards. Play three in any order. The fourth stays for the next room. Play both cards in the last room.',
              ),
              _Rule(
                'Reading a card',
                'Tap a card to turn it over. Swipe left, right or up to return it. Swipe down to play a room card.',
              ),
              _Rule(
                'Playing a card',
                'Drag to the bottom of the table. A weapon equips, replacing the old one. A heart card heals. A monster deals full damage, even if you drop it on your weapon.',
              ),
              _Rule(
                'Armed attacks',
                'Drag a weapon onto a monster. This costs two moves from the room or one from your hand. The weapon blocks damage up to its power. Each monster it defeats must be weaker than its last kill.',
              ),
              _Rule(
                'Checking the cost',
                'Hold over a target to see damage or healing before you let go. Release away from a target to cancel.',
              ),
              _Rule(
                'Healing',
                'Only the first heart card each room can heal you, up to 20 HP. Using it at full health spends the heal. Each extra item costs a move without restoring HP.',
              ),
              _Rule(
                'Fleeing',
                'Before your first move, send all four cards under the deck. You cannot flee twice in a row or in the last room.',
              ),
              _Rule(
                'Scoring',
                'At 0 HP or below you lose. Subtract the power of all unfought monsters from your final HP. Survive and score your remaining HP. Finish at 20 HP with the first health item of the last room to add its power.',
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 10),
      PixelBorderButton(label: 'Close', onPressed: () => Navigator.pop(dialog)),
    ],
  ),
);

class _Rule extends StatelessWidget {
  const _Rule(this.heading, this.body);
  final String heading, body;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            heading,
            style: tableTitle.copyWith(color: amber, fontSize: 21),
          ),
        ),
        const SizedBox(height: 4),
        Text(body, style: modalCopy),
      ],
    ),
  );
}
