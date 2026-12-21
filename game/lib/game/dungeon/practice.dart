import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/ui/menu_column.dart';
import 'package:mostly_fatal/ui/modal.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_button.dart';

import 'board.dart';
import 'board_dialogs.dart';
import 'board_widgets.dart';
import 'card_sounds.dart';
import 'deck.dart';
import 'run.dart';
import 'session.dart';

/// Two rooms on the real board with the rulebook opening. The player can
/// experiment freely, including fleeing or taking a different third move.
class PracticePage extends StatefulWidget {
  const PracticePage({super.key, this.sounds});
  final CardSounds? sounds;

  @override
  State<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<PracticePage> {
  late final _practice = DungeonSession(persist: false, deal: _deal)..start();

  static List<DungeonCard> _deal() {
    final cards = {for (final c in DungeonCard.deck) c.name: c};
    const names = [
      'Ogre',
      'Longsword',
      'Skeleton',
      'Apple',
      'Orc',
      'Bread',
      'Hydra',
      'Greatsword',
      'Rat',
      'Zombie',
      'Cheese',
      'Dagger',
      'Slime',
      'Giant Bat',
      'Health Potion',
    ];
    return [for (final name in names) cards.remove(name)!, ...cards.values];
  }

  static String? _hint(DungeonRun run) {
    if (run.flees > 0) return null;
    final visible = run.cards.map((c) => c.name).toSet();
    if (run.number == 1) {
      if (run.played == 0)
        return 'Drag the Longsword onto the Ogre. It costs two moves.';
      if (run.weapon != null &&
          run.lastKill == null &&
          visible.contains('Ogre')) {
        return 'Drag your sword onto the Ogre. You’ll take 2 damage.';
      }
      if (run.lastKill?.name == 'Ogre' && visible.contains('Skeleton')) {
        return 'Sword to Skeleton, or Apple down to heal.';
      }
    }
    if (run.number == 2) {
      if (run.lastKill?.name == 'Ogre' && visible.contains('Orc')) {
        return 'Drag your sword onto the weaker Orc.';
      }
      if (run.lastKill?.name == 'Skeleton' && visible.contains('Orc')) {
        return 'The Orc is too strong for your sword. Drag it down to fight barehanded.';
      }
      if (run.hp < DungeonRun.maxHp &&
          !run.healUsed &&
          visible.contains('Bread')) {
        return 'Drag the Bread down. Only the first item here can heal.';
      }
      if (run.lastKill?.name == 'Orc' && visible.contains('Skeleton')) {
        return 'Drag your sword onto the Skeleton. You’ll take no damage.';
      }
      if (run.healUsed && visible.contains('Apple')) {
        return 'You’ve healed here. Drag the Apple down to discard it.';
      }
    }
    return null;
  }

  @override
  void dispose() {
    _practice.dispose();
    super.dispose();
  }

  void _exit() => Navigator.of(context).pop();

  Future<void> _menu() async {
    widget.sounds?.stop();
    final action = await showGameModal<String>(
      context: context,
      title: 'Practice',
      builder: (dialog) => SingleChildScrollView(
        child: MenuColumn(
          spacing: 9,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Text(
                'Clear two rooms. Practice leaves your saved run untouched.',
                style: modalCopy,
                textAlign: TextAlign.center,
              ),
            ),
            for (final label in [
              'Resume',
              'How to play',
              'Start again',
              'Main menu',
            ])
              PixelBorderButton(
                label: label,
                onPressed: () => Navigator.pop(dialog, label),
              ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'How to play':
        await showFieldGuide(context);
      case 'Start again':
        _practice.start();
      case 'Main menu':
        _exit();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: panel,
    body: ListenableBuilder(
      listenable: _practice,
      builder: (context, _) {
        if (_practice.run!.cleared >= 2) {
          return TableResult(
            title: 'Practice complete',
            children: [
              const Text(
                'You cleared two rooms. In a full run, survive all 44 cards. Face both cards in the last room.',
                textAlign: TextAlign.center,
                style: modalCopy,
              ),
              PixelBorderButton(label: 'Main menu', onPressed: _exit),
              PixelBorderButton(label: 'Try again', onPressed: _practice.start),
            ],
          );
        }
        return DungeonBoard(
          session: _practice,
          sounds: widget.sounds,
          practiceHint: _hint,
          onMenu: _menu,
          onRestart: _practice.start,
          onLeave: _exit,
        );
      },
    ),
  );
}
