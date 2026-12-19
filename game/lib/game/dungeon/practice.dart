import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_button.dart';

import 'board.dart';
import 'board_dialogs.dart';
import 'board_widgets.dart';
import 'deck.dart';
import 'run.dart';
import 'session.dart';

/// Two rooms on the real board with the rulebook opening. The player can
/// experiment freely, including fleeing or taking a different third move.
class PracticePage extends StatefulWidget {
  const PracticePage({super.key});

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
        return 'Drag the Longsword onto the Ogre to equip and attack in two moves.';
      if (run.weapon != null &&
          run.lastKill == null &&
          visible.contains('Ogre')) {
        return 'Drag the equipped Longsword onto the Ogre. You’ll take 2 damage.';
      }
      if (run.lastKill?.name == 'Ogre' && visible.contains('Skeleton')) {
        return 'Drag your sword onto the Skeleton or the Apple to Health. The other card stays.';
      }
    }
    if (run.number == 2) {
      if (run.lastKill?.name == 'Ogre' && visible.contains('Orc')) {
        return 'The Orc is weaker than the Ogre. Drag your sword onto the Orc.';
      }
      if (run.lastKill?.name == 'Skeleton' && visible.contains('Orc')) {
        return 'Your sword needs a weaker monster. Drag the Orc to Bare hands.';
      }
      if (run.hp < DungeonRun.maxHp &&
          !run.healUsed &&
          visible.contains('Bread')) {
        return 'Drag the Bread to Health. Only your first heart card here can heal.';
      }
      if (run.lastKill?.name == 'Orc' && visible.contains('Skeleton')) {
        return 'Drag your sword onto the Skeleton. You’ll take no damage.';
      }
      if (run.healUsed && visible.contains('Apple')) {
        return 'Drag the Apple to Health to discard it. You’ve already healed here.';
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
    final action = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Practice'),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Text(
              'Clear two rooms. Practice leaves your saved run untouched.',
            ),
          ),
          for (final label in [
            'Resume',
            'How to play',
            'Start again',
            'Main menu',
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, label),
              child: SizedBox(
                height: 40,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(label),
                ),
              ),
            ),
        ],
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
          return SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 390),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Practice complete',
                        style: TextStyle(color: amber, fontSize: 26),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'You cleared two rooms. In a full run, survive all 44 cards. Face both cards in the last room.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: ivory, fontSize: 17),
                      ),
                      const SizedBox(height: 22),
                      PixelBorderButton(label: 'Main menu', onPressed: _exit),
                      const SizedBox(height: 12),
                      PixelBorderButton(
                        label: 'Try again',
                        onPressed: _practice.start,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        return DungeonBoard(
          session: _practice,
          practiceHint: _hint,
          onMenu: _menu,
          onRestart: _practice.start,
          onLeave: _exit,
        );
      },
    ),
  );
}
