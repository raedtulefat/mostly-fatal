import 'package:mostly_fatal/game.dart';
import 'package:mostly_fatal/settings/game_settings_controller.dart';

class GameSettingsApplier {
  void applyAll({
    required ShellGame game,
    required Map<GameSettingToggle, bool> settings,
    required void Function(bool showPrompt) setPromptBannerVisible,
  }) {
    final promptBanner = settings[GameSettingToggle.promptBanner];
    if (promptBanner != null) {
      setPromptBannerVisible(promptBanner);
    }

    final debugEnabled = settings[GameSettingToggle.debugEnabled] ?? true;

    for (final entry in _debugFlagForSetting.entries) {
      final value = settings[entry.key];
      if (value == null) {
        continue;
      }
      game.setDebugUiFlag(entry.value, debugEnabled ? value : false);
    }
  }
}

const Map<GameSettingToggle, DebugUiLayer> _debugFlagForSetting =
    <GameSettingToggle, DebugUiLayer>{
  GameSettingToggle.debugInfoText: DebugUiLayer.infoText,
  GameSettingToggle.debugRenderCounter: DebugUiLayer.renderCounter,
  GameSettingToggle.debugGameLogs: DebugUiLayer.gameLogs,
  GameSettingToggle.debugGameboardOutline: DebugUiLayer.gameboardOutline,
  GameSettingToggle.debugScreenTiles: DebugUiLayer.screenTiles,
};
