import "package:flutter/foundation.dart"
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import "package:material_ui/material_ui.dart";

import "package:mostly_fatal/game.dart";
import "package:mostly_fatal/game/dungeon/board_dialogs.dart";
import "package:mostly_fatal/menus/launch_message.dart";
import "package:mostly_fatal/menus/menu_overlay_types.dart";
import "package:mostly_fatal/menus/menu_style.dart";
import "package:mostly_fatal/settings/board_floor.dart";
import "package:mostly_fatal/settings/game_settings_controller.dart";
import "package:mostly_fatal/ui/menu_column.dart";
import "package:mostly_fatal/ui/pixel/pixel_border_button.dart";
import "package:mostly_fatal/services/external/pi/pi_prompt_page.dart";
import "package:mostly_fatal/services/external/kanban/kanban_note_client.dart";

import "package:mostly_fatal/menus/card_builder.dart";

import "button_builder.dart";

class PlayerSettingsMenu extends StatelessWidget {
  const PlayerSettingsMenu({
    super.key,
    required this.cardSounds,
    required this.onSoundChanged,
  });
  final bool cardSounds;
  final ValueChanged<bool> onSoundChanged;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Column(
      children: [
        const Material(
          color: Colors.transparent,
          child: TabBar(
            labelPadding: EdgeInsets.zero,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            indicatorColor: menuFillPrimary,
            tabs: [
              Tab(icon: Icon(Icons.sports_esports_outlined), text: "Gameplay"),
              Tab(icon: Icon(Icons.volume_up_outlined), text: "Sound"),
              Tab(icon: Icon(Icons.info_outline), text: "Credits"),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            children: [
              const SizedBox.shrink(),
              SingleChildScrollView(
                child: SwitchListTile(
                  title: const Text(
                    "Card and chip sounds",
                    style: TextStyle(color: Colors.white),
                  ),
                  activeThumbColor: const Color(0xffffd797),
                  activeTrackColor: const Color(0xff95501e),
                  inactiveThumbColor: menuFillPrimary,
                  inactiveTrackColor: menuFillMid,
                  value: cardSounds,
                  onChanged: onSoundChanged,
                ),
              ),
              const SizedBox.shrink(),
            ],
          ),
        ),
      ],
    ),
  );
}

enum _SettingsTab { config, debug, kanban, builder, buttons }

class SettingsMenu extends StatelessWidget {
  const SettingsMenu({
    required this.game,
    required this.developerMode,
    required this.debugEnabled,
    required this.showPrompt,
    required this.onSettingChanged,
    required this.runWithLoading,
    required this.onRequestClose,
  });

  final ShellGame game;
  final bool developerMode;
  final bool debugEnabled;
  final bool showPrompt;
  final void Function(GameSettingToggle, bool? value) onSettingChanged;
  final LoadingRunner runWithLoading;
  final VoidCallback onRequestClose;

  @override
  Widget build(BuildContext context) {
    final tabs = DefaultTabController(
      length: _SettingsTab.values.length,
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            child: TabBar(
              labelPadding: const EdgeInsets.symmetric(horizontal: 3),
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white54,
              indicatorColor: menuFillPrimary,
              tabs: const [
                Tab(icon: Icon(Icons.tune), text: "Config"),
                Tab(icon: Icon(Icons.bug_report), text: "Debug"),
                Tab(icon: Icon(Icons.view_kanban), text: "Kanban"),
                Tab(
                  icon: Icon(Icons.style_outlined),
                  child: FittedBox(child: Text("Card Builder")),
                ),
                Tab(
                  icon: Icon(Icons.smart_button_outlined),
                  child: FittedBox(child: Text("Button Builder")),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: TabBarView(
              children: [
                for (final tab in _SettingsTab.values)
                  if (tab == _SettingsTab.builder)
                    const CardBuilderTab()
                  else if (tab == _SettingsTab.buttons)
                    const ButtonBuilderTab()
                  else
                    SingleChildScrollView(
                      child: _SettingsMenuBody(
                        tab: tab,
                        game: game,
                        developerMode: developerMode,
                        debugEnabled: debugEnabled,
                        showPrompt: showPrompt,
                        onSettingChanged: onSettingChanged,
                        onRequestClose: onRequestClose,
                        runWithLoading: runWithLoading,
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
    // Let Tab reach the controls while the game canvas is behind this panel.
    return FocusScope(
      child: Focus(autofocus: true, skipTraversal: true, child: tabs),
    );
  }
}

class _SettingsSectionHeader extends StatelessWidget {
  const _SettingsSectionHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
    );
  }
}

class _SettingsMenuBody extends StatelessWidget {
  const _SettingsMenuBody({
    required this.tab,
    required this.game,
    required this.developerMode,
    required this.debugEnabled,
    required this.showPrompt,
    required this.onSettingChanged,
    required this.runWithLoading,
    required this.onRequestClose,
  });

  final _SettingsTab tab;
  final ShellGame game;
  final bool developerMode;
  final bool debugEnabled;
  final bool showPrompt;
  final void Function(GameSettingToggle, bool? value) onSettingChanged;
  final LoadingRunner runWithLoading;
  final VoidCallback onRequestClose;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<DebugUiState>(
      valueListenable: game.debugUiListenable,
      builder: (context, state, _) {
        final options = <_SettingsOption>[
          _SettingsOption(
            label: "Debug info",
            value: state.infoText,
            setting: GameSettingToggle.debugInfoText,
          ),
          _SettingsOption(
            label: "Render counter",
            value: state.renderCounter,
            setting: GameSettingToggle.debugRenderCounter,
          ),
          _SettingsOption(
            label: "Gameboard outline",
            value: state.gameboardOutline,
            setting: GameSettingToggle.debugGameboardOutline,
          ),
          _SettingsOption(
            label: "Screen tiles",
            value: state.screenTiles,
            setting: GameSettingToggle.debugScreenTiles,
          ),
        ];

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: switch (tab) {
            _SettingsTab.config => _buildConfigTab(context, state),
            _SettingsTab.debug => _buildDebugTab(context, options),
            _SettingsTab.kanban => _buildKanbanTab(context),
            _SettingsTab.builder => const CardBuilderTab(),
            _SettingsTab.buttons => const ButtonBuilderTab(),
          },
        );
      },
    );
  }

  Widget _buildConfigTab(BuildContext context, DebugUiState state) {
    return MenuColumn(
      spacing: 8,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SettingsSectionHeader("Board floor"),
        const _BoardFloorPicker(),
        const SizedBox(height: 12),
        const _SettingsSectionHeader("Configurations"),
        const ReadingSpeedControl(),
        _SettingsCheckboxRow(
          label: "Game logs",
          value: state.gameLogs,
          onChanged: (value) =>
              onSettingChanged(GameSettingToggle.debugGameLogs, value),
        ),
      ],
    );
  }

  Widget _buildDebugTab(BuildContext context, List<_SettingsOption> options) {
    final piBridgeEnabled =
        kIsWeb || defaultTargetPlatform == TargetPlatform.linux;

    return MenuColumn(
      spacing: 8,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SettingsSectionHeader("Debug settings"),
        PixelBorderButton(
          label: piBridgeEnabled ? "Pi" : "Pi (web/linux only)",
          fillColor: menuFillDark,
          textColor: menuTextLight,
          minHeight: 40,
          onPressed: piBridgeEnabled
              ? () {
                  // Open Pi prompt page (live call to pi-bridge).
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PiPromptPage()),
                  );
                }
              : null,
        ),
        _SettingsCheckboxRow(
          label: "Developer mode",
          value: developerMode,
          onChanged: (value) =>
              onSettingChanged(GameSettingToggle.developerMode, value),
        ),
        _SettingsCheckboxRow(
          label: "QA focus",
          value: showPrompt,
          onChanged: (value) =>
              onSettingChanged(GameSettingToggle.promptBanner, value),
        ),
        for (final option in options)
          _SettingsCheckboxRow(
            label: option.label,
            value: option.value,
            onChanged: (value) => onSettingChanged(option.setting, value),
          ),
        PixelBorderButton(
          label: "Debug shuffle",
          fillColor: menuFillPrimary,
          textColor: menuTextDark,
          minHeight: 40,
          onPressed: () async {
            await runWithLoading(() async {
              if (!context.mounted ||
                  !await canStartNewRun(context, game.session))
                return;
              if (!context.mounted) return;
              onRequestClose();
              await game.startNewRun();
            });
          },
        ),
      ],
    );
  }

  Widget _buildKanbanTab(BuildContext context) {
    final controller = TextEditingController();

    Future<void> submit() async {
      final note = controller.text.trim();
      if (note.isEmpty) {
        return;
      }

      try {
        await submitKanbanNote(note);
        controller.clear();
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text("Saved")));
        }
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text("Save failed")));
        }
      }
    }

    if (!kIsWeb) {
      return const MenuColumn(
        spacing: 8,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SettingsSectionHeader("Kanban"),
          Text(
            "Kanban submit is web-only",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54),
          ),
        ],
      );
    }

    return MenuColumn(
      spacing: 8,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SettingsSectionHeader("Kanban"),
        // Minimal inline form: no extra background panel.
        TextField(
          controller: controller,
          minLines: 6,
          maxLines: 12,
          cursorColor: menuTextLight,
          style: const TextStyle(
            color: menuTextLight,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: "Type markdown...",
            hintStyle: const TextStyle(color: Colors.white54, fontSize: 14),
            filled: true,
            fillColor: menuFillDark,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(0),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        PixelBorderButton(
          label: "Submit",
          fillColor: menuFillPrimary,
          textColor: menuTextDark,
          minHeight: 40,
          onPressed: () async => submit(),
        ),
      ],
    );
  }
}

class _BoardFloorPicker extends StatelessWidget {
  const _BoardFloorPicker();

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: ValueListenableBuilder<BoardFloor>(
        valueListenable: boardFloor,
        builder: (context, selected, _) => Row(
          spacing: 12,
          children: [
            for (final floor in BoardFloor.values)
              Expanded(child: _sample(floor, floor == selected)),
          ],
        ),
      ),
    ),
  );

  Widget _sample(BoardFloor floor, bool selected) {
    const gold = Color(0xffffcf80);
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      child: Material(
        color: menuFillDark,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9),
          side: BorderSide(
            color: selected ? gold : Colors.white30,
            width: selected ? 2.5 : 1,
          ),
        ),
        child: Ink.image(
          image: AssetImage(floor.asset),
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          height: 102,
          child: InkWell(
            key: ValueKey('board-floor-${floor.name}'),
            onTap: () => selectBoardFloor(floor),
            focusColor: const Color(0x66fff4c8),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0xed0b0604)],
                      stops: [.40, 1],
                    ),
                  ),
                ),
                if (selected)
                  const Positioned(
                    right: 8,
                    top: 8,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: gold,
                        shape: BoxShape.circle,
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(3),
                        child: Icon(
                          Icons.check_rounded,
                          size: 17,
                          color: Color(0xff241209),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 10,
                  left: 8,
                  right: 8,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      floor.label,
                      style: TextStyle(
                        fontFamily: 'Crimson Pro',
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        color: selected ? gold : const Color(0xffffefcf),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsOption {
  const _SettingsOption({
    required this.label,
    required this.value,
    required this.setting,
  });

  final String label;
  final bool value;
  final GameSettingToggle setting;
}

class _SettingsCheckboxRow extends StatelessWidget {
  const _SettingsCheckboxRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    final stateLabel = value ? "ON" : "OFF";
    return PixelBorderButton(
      label: "$label: $stateLabel",
      fillColor: menuFillDark,
      textColor: menuTextLight,
      minHeight: 36,
      onPressed: () => onChanged(!value),
    );
  }
}
