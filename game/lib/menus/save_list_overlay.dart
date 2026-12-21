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
      final canContinue = session.canContinue;
      final detail = switch (session.loadProblem) {
        LoadProblem.damaged => 'Save unreadable',
        LoadProblem.unavailable => 'Storage unavailable',
        null when !canContinue => 'No saved run',
        null => session.saveFailed ? 'Unsaved' : null,
      };
      return PixelBorderButton(
        label: 'Continue',
        detail: detail,
        fillColor: menuFillDark,
        textColor: menuTextLight,
        onPressed: canContinue ? onContinue : null,
      );
    },
  );
}
