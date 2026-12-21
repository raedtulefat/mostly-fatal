import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart'
    show HardwareKeyboard, KeyDownEvent, KeyEvent, LogicalKeyboardKey;
import 'package:mostly_fatal/game.dart' hide GameMode;
import 'package:mostly_fatal/game/game_mode.dart';
import 'package:mostly_fatal/game/dungeon/board.dart';
import 'package:mostly_fatal/game/dungeon/board_dialogs.dart';
import 'package:mostly_fatal/game/dungeon/card_sounds.dart';
import 'package:mostly_fatal/game/dungeon/practice.dart';
import 'package:mostly_fatal/menus/main_menu_overlay.dart';
import 'package:mostly_fatal/menus/menu_style.dart';
import 'package:mostly_fatal/menus/settings_menu.dart';
import 'package:mostly_fatal/settings/game_settings_applier.dart';
import 'package:mostly_fatal/settings/game_settings_controller.dart';
import 'package:mostly_fatal/settings/settings_storage.dart';
import 'package:mostly_fatal/ui/menu_column.dart';
import 'package:mostly_fatal/ui/modal.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_button.dart';

const String _kTestHubFocusText =
    'In Practice, drop the Longsword on the Apple, then on the Ogre. '
    'Listen for the warning and landing, then a sharper hit.';
const String _kQaPromptFallbackText =
    'Lift a card and put it back a few times. Drag it to the bottom. '
    'Listen for small changes in the same landing sound.';

class MenuOverlay extends StatefulWidget {
  const MenuOverlay({
    required this.game,
    this.onReady,
    this.launchComplete,
    this.cardSounds,
  }) : super();
  final CardSounds? cardSounds;
  final Future<void>? launchComplete;
  final VoidCallback? onReady;

  static const String testHubFocusText = _kTestHubFocusText;
  static const String qaPromptFallbackText = _kQaPromptFallbackText;

  final ShellGame game;

  @override
  State<MenuOverlay> createState() => _MenuOverlayState();
}

class _MenuOverlayState extends State<MenuOverlay> {
  bool _soundEnabled = GameSettingToggle.cardSounds.defaultValue;
  CardSounds? get _sounds => _soundEnabled ? widget.cardSounds : null;
  bool _showPrompt = GameSettingToggle.promptBanner.defaultValue;
  bool _showGameMenu = false;
  bool _showSettingsModal = false;
  bool _adminSettings = false;
  bool _developerMode = GameSettingToggle.developerMode.defaultValue;
  bool _debugEnabled = GameSettingToggle.debugEnabled.defaultValue;
  late GameMode _lastMode;
  bool _promptDismissedForRun = false;
  final GameSettingsController _settings = GameSettingsController(
    SettingsStorage(),
  );
  final GameSettingsApplier _settingsApplier = GameSettingsApplier();
  late Future<void> _settingsLoadFuture;
  late final VoidCallback _modeListener;
  late final VoidCallback _debugMenuListener;

  void _handleSettingToggle(GameSettingToggle setting, bool? value) {
    _updateSetting(setting, value ?? false, persist: true);
  }

  bool _busy = false;

  Future<T?> _runWithLoading<T>(Future<T> Function() task) async {
    if (_busy || widget.game.isCardsLoading) return null;
    _busy = true;
    try {
      await _settingsLoadFuture;
      if (!mounted) return null;
      return await task();
    } finally {
      _busy = false;
    }
  }

  void _toggleGameMenu() {
    widget.game.setDebugMenuVisible(!_showGameMenu);
  }

  void _closeGameMenu() {
    if (_showGameMenu) {
      widget.game.setDebugMenuVisible(false);
    }
  }

  void _openSettingsModal({bool admin = false}) {
    if (_showSettingsModal) {
      return;
    }
    setState(() {
      _adminSettings = admin;
      _showSettingsModal = true;
    });
  }

  void _closeSettingsModal() {
    if (!_showSettingsModal) {
      return;
    }
    setState(() {
      _showSettingsModal = false;
    });
  }

  void _openSettingsFromGameMenu({bool admin = false}) {
    _closeGameMenu();
    _openSettingsModal(admin: admin);
  }

  void _closeAllModals() {
    _closeSettingsModal();
    _closeGameMenu();
  }

  @override
  void initState() {
    super.initState();
    _lastMode = widget.game.gameMode;
    _modeListener = _handleModeChange;
    _debugMenuListener = _handleDebugMenuVisibility;
    widget.game.gameModeListenable.addListener(_modeListener);
    widget.game.debugMenuVisibilityListenable.addListener(_debugMenuListener);
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
    _settingsLoadFuture = _loadSettings().then((_) => widget.onReady?.call());
  }

  @override
  void didUpdateWidget(covariant MenuOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.game != widget.game) {
      oldWidget.game.gameModeListenable.removeListener(_modeListener);
      oldWidget.game.debugMenuVisibilityListenable.removeListener(
        _debugMenuListener,
      );
      widget.game.gameModeListenable.addListener(_modeListener);
      widget.game.debugMenuVisibilityListenable.addListener(_debugMenuListener);
      setState(() {
        _showGameMenu = false;
        _showSettingsModal = false;
        _promptDismissedForRun = false;
        _lastMode = widget.game.gameMode;
        _showPrompt = _settings.get(GameSettingToggle.promptBanner);
      });
      _applySettingsToGame();
    }
  }

  @override
  void dispose() {
    widget.cardSounds?.dispose();
    widget.game.gameModeListenable.removeListener(_modeListener);
    widget.game.debugMenuVisibilityListenable.removeListener(
      _debugMenuListener,
    );
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    super.dispose();
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (!mounted || event is! KeyDownEvent) {
      return false;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      if (ModalRoute.of(context)?.isCurrent == false) return false;
      if (_showPrompt) {
        _handleSettingToggle(GameSettingToggle.promptBanner, false);
      }
      _closeAllModals();
      widget.game.triggerDebugOverlayToggle(fromMenuOverlay: true);
    }
    return false;
  }

  Future<void> _loadSettings() async {
    await Future.wait([_settings.load(), widget.game.session.load()]);
    if (!mounted) {
      return;
    }
    _applySettingsToGame();
    if (_lastMode == GameMode.playing) {
      _restorePromptForRun();
    }
    if (!kIsWeb) await _startDeveloperModeIfNeeded();
  }

  Future<void> _updateSetting(
    GameSettingToggle setting,
    bool next, {
    required bool persist,
  }) async {
    if (persist) {
      await _settings.set(setting, next);
    }
    if (!mounted) return;
    // Dismissing the prompt with Escape must not undo the debug display toggle.
    if (setting == GameSettingToggle.promptBanner) {
      _setPromptBannerVisible(_settings.get(setting));
      return;
    }
    _applySettingsToGame();
    if (setting == GameSettingToggle.developerMode) {
      await _startDeveloperModeIfNeeded();
    }
  }

  void _applySettingsToGame() {
    final developerMode = _settings.get(GameSettingToggle.developerMode);
    final debugEnabled = _settings.get(GameSettingToggle.debugEnabled);
    final soundEnabled = _settings.get(GameSettingToggle.cardSounds);
    if (soundEnabled) {
      widget.cardSounds?.prepare();
    } else {
      widget.cardSounds?.stop();
    }
    if (_developerMode != developerMode ||
        _debugEnabled != debugEnabled ||
        _soundEnabled != soundEnabled) {
      setState(() {
        _soundEnabled = soundEnabled;
        _developerMode = developerMode;
        _debugEnabled = debugEnabled;
      });
    }
    _settingsApplier.applyAll(
      game: widget.game,
      settings: _settings.snapshot(),
      setPromptBannerVisible: _setPromptBannerVisible,
    );
  }

  Future<void> _startDeveloperModeIfNeeded() async {
    if (!_developerMode ||
        widget.game.gameMode == GameMode.playing ||
        widget.game.isCardsLoading) {
      return;
    }
    if (widget.game.session.canContinue) {
      await widget.game.continueRun();
    } else if (widget.game.session.loadProblem == null) {
      await widget.game.startNewRun();
    }
  }

  void _setPromptBannerVisible(bool showPrompt) {
    if (_showPrompt == showPrompt) {
      if (showPrompt && _promptDismissedForRun) {
        setState(() {
          _promptDismissedForRun = false;
        });
      }
      return;
    }
    setState(() {
      _showPrompt = showPrompt;
      _promptDismissedForRun = false;
    });
  }

  void _restorePromptForRun() {
    final showPrompt = _settings.get(GameSettingToggle.promptBanner);
    setState(() {
      _promptDismissedForRun = false;
      _showPrompt = showPrompt;
    });
  }

  void _handleModeChange() {
    final nextMode = widget.game.gameMode;
    if (nextMode == _lastMode) {
      return;
    }
    if (nextMode == GameMode.playing) {
      final showPrompt = _settings.get(GameSettingToggle.promptBanner);
      setState(() {
        _lastMode = nextMode;
        _promptDismissedForRun = false;
        _showPrompt = showPrompt;
        _showSettingsModal = false;
      });
      return;
    }
    setState(() {
      _lastMode = nextMode;
      _showSettingsModal = false;
    });
  }

  void _handleDebugMenuVisibility() {
    final isVisible = widget.game.isDebugMenuVisible;
    if (_showGameMenu == isVisible) {
      return;
    }
    setState(() {
      _showGameMenu = isVisible;
      if (isVisible) {
        _showSettingsModal = false;
      }
    });
  }

  Future<void> _handleExitToMenu() async {
    await _runWithLoading(widget.game.saveAndReturnToMainMenu);
  }

  Future<void> _restart() async {
    await _runWithLoading(() async {
      if (!mounted) return;
      if (await canStartNewRun(context, widget.game.session) && mounted) {
        await widget.game.startNewRun();
      }
    });
  }

  void _back() {
    if (_showSettingsModal || _showGameMenu) {
      _closeAllModals();
    } else if (widget.game.session.run?.finished == true) {
      _handleExitToMenu();
    } else if (_lastMode == GameMode.playing) {
      _toggleGameMenu();
    }
  }

  @override
  Widget build(BuildContext context) {
    final playing = _lastMode == GameMode.playing;
    final suspended = _showGameMenu || _showSettingsModal;
    return PopScope(
      canPop: !playing && !suspended,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (playing)
            ExcludeSemantics(
              excluding: suspended,
              child: DungeonBoard(
                session: widget.game.session,
                sounds: _sounds,
                launchComplete: widget.launchComplete,
                onMenu: _toggleGameMenu,
                onRestart: _restart,
                onLeave: _handleExitToMenu,
                suspended: suspended,
              ),
            )
          else
            ExcludeSemantics(
              excluding: suspended,
              child: ExcludeFocus(
                excluding: suspended,
                child: TickerMode(
                  enabled: !suspended,
                  child: MainMenuOverlay(
                    game: widget.game,
                    onSettingsTap: _openSettingsModal,
                    onAdminSettingsTap: () => _openSettingsModal(admin: true),
                    onHowToPlay: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PracticePage(sounds: _sounds),
                      ),
                    ),
                    runWithLoading: _runWithLoading,
                  ),
                ),
              ),
            ),
          if (_showGameMenu)
            Positioned.fill(
              child: Modal(
                title: 'Game Menu',
                heightFraction: 0.92,
                onClose: _closeGameMenu,
                child: SingleChildScrollView(
                  child: MenuColumn(
                    spacing: 12,
                    children: [
                      PixelBorderButton(
                        label: 'Restart Run',
                        fillColor: menuFillPrimary,
                        textColor: menuTextDark,
                        minHeight: 40,
                        onPressed: _restart,
                      ),
                      PixelBorderButton(
                        label: 'Quit to Menu',
                        fillColor: menuFillPrimary,
                        textColor: menuTextDark,
                        minHeight: 40,
                        onPressed: _handleExitToMenu,
                      ),
                      PixelBorderButton(
                        label: 'Settings',
                        fillColor: menuFillDark,
                        textColor: menuTextLight,
                        minHeight: 40,
                        onPressed: _openSettingsFromGameMenu,
                      ),
                      PixelBorderButton(
                        label: 'Admin Settings',
                        fillColor: menuFillDark,
                        textColor: menuTextLight,
                        minHeight: 40,
                        onPressed: () => _openSettingsFromGameMenu(admin: true),
                      ),
                      PixelBorderButton(
                        label: 'How to Play',
                        onPressed: () => showFieldGuide(context),
                      ),
                      PixelBorderButton(
                        label: 'Resume',
                        onPressed: _closeGameMenu,
                      ),
                      if (widget.game.session.canContinue)
                        Text(
                          widget.game.session.saveFailed
                              ? 'Progress is in memory only. Return to the board to retry saving.'
                              : 'Continue resumes this run on this device.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white),
                        ),
                      if (_showPrompt && !_promptDismissedForRun)
                        Dismissible(
                          key: const ValueKey('qa-focus-banner'),
                          direction: DismissDirection.up,
                          resizeDuration: null,
                          onDismissed: (_) =>
                              setState(() => _promptDismissedForRun = true),
                          child: const _DebugPromptBannerBody(
                            text: _kQaPromptFallbackText,
                          ),
                        ),
                      if (_debugEnabled) _TestConsole(game: widget.game),
                    ],
                  ),
                ),
              ),
            ),
          if (_showSettingsModal)
            Positioned.fill(
              child: Modal(
                title: _adminSettings ? 'Admin Settings' : 'Settings',
                maxWidth: 900,
                heightFraction: 0.92,
                onClose: _closeSettingsModal,
                child: !_adminSettings
                    ? PlayerSettingsMenu(
                        cardSounds: _soundEnabled,
                        onSoundChanged: (value) => _handleSettingToggle(
                          GameSettingToggle.cardSounds,
                          value,
                        ),
                      )
                    : SettingsMenu(
                        game: widget.game,
                        developerMode: _developerMode,
                        debugEnabled: _debugEnabled,
                        showPrompt: _showPrompt,
                        onSettingChanged: _handleSettingToggle,
                        runWithLoading: _runWithLoading,
                        onRequestClose: _closeSettingsModal,
                      ),
              ),
            ),

          ValueListenableBuilder<bool>(
            valueListenable: widget.game.cardsLoadingListenable,
            builder: (context, loading, _) => loading
                ? const ColoredBox(
                    color: Colors.black,
                    child: Center(child: CircularProgressIndicator()),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _DebugPromptBannerBody extends StatelessWidget {
  const _DebugPromptBannerBody({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xEB4A0E0E),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(color: Colors.black54, offset: Offset(0, 3), blurRadius: 8),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: SelectionArea(
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

class _TestConsole extends StatelessWidget {
  const _TestConsole({required this.game});
  final ShellGame game;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<DebugUiState>(
    valueListenable: game.debugUiListenable,
    builder: (context, flags, _) {
      final run = game.session.run;
      if (!flags.anyEnabled || run == null) return const SizedBox.shrink();
      final last = game.session.moves.lastOrNull;
      final lines = [
        'Test Console',
        _kTestHubFocusText,
        if (flags.infoText)
          'Room ${run.number} · ${run.hp} HP · ${run.movesLeft} moves left',
        if (flags.renderCounter)
          '${run.cards.length} visible · ${run.draw.length} in deck · ${run.resolved} resolved',
        if (flags.gameLogs && last != null)
          'Last move · ${last.kind.name} ${last.target?.name ?? ""}',
        if (flags.gameboardOutline)
          'Weapon · ${run.weapon?.name ?? "None"} · Last kill · ${run.lastKill?.name ?? "None"}',
        if (flags.screenTiles)
          'Slots · ${run.slots.map((c) => c?.name ?? "Empty").join(" · ")}',
      ];
      return SelectionArea(
        child: Text(
          lines.join('\n'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, height: 1.5),
        ),
      );
    },
  );
}
