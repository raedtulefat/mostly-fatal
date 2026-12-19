import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/game/dungeon/session.dart';
import 'package:mostly_fatal/menus/menu_style.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_button.dart';

/// A single checkpoint can be resumed directly on the main menu.
class ContinueRunButton extends StatelessWidget {
  const ContinueRunButton({
    super.key,
    required this.session,
    required this.onContinue,
  });

  final DungeonSession session;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      final run = session.run;
      final detail = switch (session.loadProblem) {
        LoadProblem.damaged => 'Save unreadable',
        LoadProblem.unavailable => 'Storage unavailable',
        null when run != null && !run.finished =>
          'Room ${run.number} · ${run.hp} HP${session.saveFailed ? " · Unsaved" : ""}',
        null => 'No saved run',
      };
      return PixelBorderButton(
        label: 'Continue',
        detail: detail,
        fillColor: menuFillDark,
        textColor: menuTextLight,
        onPressed: session.canContinue ? onContinue : null,
      );
    },
  );
}
