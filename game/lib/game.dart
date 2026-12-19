import 'package:mostly_fatal/game/internal/shell_game_impl.dart';

export 'game/debug/debug_ui_controller.dart' show DebugUiState, DebugUiLayer;
export 'game/game_mode.dart';

class ShellGame extends ShellGameImpl {
  ShellGame({super.session});
}
