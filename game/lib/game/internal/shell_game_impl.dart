import 'package:flame/game.dart';
import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;
import 'package:mostly_fatal/game/debug/debug_ui_controller.dart';
import 'package:mostly_fatal/game/dungeon/session.dart';
import 'package:mostly_fatal/game/game_mode.dart';

/// Owns the single live run. The same Flutter board renders and hit-tests
/// every card, so the Flame shell needs no separate copy of the game state.
class ShellGameImpl extends FlameGame {
  ShellGameImpl({DungeonSession? session})
    : _ownsSession = session == null,
      session = session ?? DungeonSession();

  final DungeonSession session;
  final bool _ownsSession;
  bool _disposed = false;
  final _gameMode = ValueNotifier(GameMode.mainMenu);
  final _cardsLoading = ValueNotifier(false);
  final _debugMenuVisible = ValueNotifier(false);
  final _debugUiState = ValueNotifier(const DebugUiState());

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    // The board only ticks during an actual animation.
    pauseEngine();
  }

  @override
  void onDispose() {
    _disposed = true;
    if (_ownsSession) session.dispose();
    _gameMode.dispose();
    _cardsLoading.dispose();
    _debugMenuVisible.dispose();
    _debugUiState.dispose();
    super.onDispose();
  }

  Future<void> startNewRun() => _enterRun(replace: true);

  Future<void> continueRun() => _enterRun(replace: false);

  Future<void> _enterRun({required bool replace}) async {
    if (_disposed || isCardsLoading) return;
    _cardsLoading.value = true;
    try {
      await session.load();
      if (_disposed) return;
      if (replace) session.start();
      if (!session.canContinue) return;
      setDebugMenuVisible(false);
      _gameMode.value = GameMode.playing;
    } finally {
      if (!_disposed) _cardsLoading.value = false;
    }
  }

  Future<void> saveAndReturnToMainMenu() async {
    if (_disposed || isCardsLoading) return;
    _cardsLoading.value = true;
    try {
      if (session.saveFailed) session.retrySave();
      await session.saved;
      if (_disposed) return;
      setDebugMenuVisible(false);
      _gameMode.value = GameMode.mainMenu;
    } finally {
      if (!_disposed) _cardsLoading.value = false;
    }
  }

  ValueListenable<GameMode> get gameModeListenable => _gameMode;

  GameMode get gameMode => _gameMode.value;

  ValueListenable<bool> get cardsLoadingListenable => _cardsLoading;

  bool get isCardsLoading => _cardsLoading.value;

  ValueListenable<bool> get debugMenuVisibilityListenable => _debugMenuVisible;

  bool get isDebugMenuVisible => _debugMenuVisible.value;

  ValueListenable<DebugUiState> get debugUiListenable => _debugUiState;

  DebugUiState get debugUiState => _debugUiState.value;

  void setDebugMenuVisible(bool visible) {
    if (_debugMenuVisible.value == visible) {
      return;
    }
    _debugMenuVisible.value = visible;
  }

  void setDebugUiFlag(DebugUiLayer layer, bool enabled) {
    final state = _debugUiState.value;
    _debugUiState.value = _updatedDebugState(state, layer, enabled);
  }

  void setDebugUiState(DebugUiState state) {
    _debugUiState.value = state;
  }

  void triggerDebugOverlayToggle({bool fromMenuOverlay = false}) {
    _debugUiState.value = _debugUiState.value.anyEnabled
        ? const DebugUiState()
        : DebugUiState.allEnabled;
  }

  DebugUiState _updatedDebugState(
    DebugUiState state,
    DebugUiLayer layer,
    bool enabled,
  ) {
    switch (layer) {
      case DebugUiLayer.grid:
        return state.copyWith(grid: enabled);
      case DebugUiLayer.floorHighlights:
        return state.copyWith(floorHighlights: enabled);
      case DebugUiLayer.wallHighlights:
        return state.copyWith(wallHighlights: enabled);
      case DebugUiLayer.walkables:
        return state.copyWith(walkables: enabled);
      case DebugUiLayer.tileInfo:
        return state.copyWith(tileInfo: enabled);
      case DebugUiLayer.infoText:
        return state.copyWith(infoText: enabled);
      case DebugUiLayer.healthBars:
        return state.copyWith(healthBars: enabled);
      case DebugUiLayer.playerTileHighlight:
        return state.copyWith(playerTileHighlight: enabled);
      case DebugUiLayer.renderCounter:
        return state.copyWith(renderCounter: enabled);
      case DebugUiLayer.pathFinder:
        return state.copyWith(pathFinder: enabled);
      case DebugUiLayer.gameLogs:
        return state.copyWith(gameLogs: enabled);
      case DebugUiLayer.gameboardOutline:
        return state.copyWith(gameboardOutline: enabled);
      case DebugUiLayer.screenTiles:
        return state.copyWith(screenTiles: enabled);
      case DebugUiLayer.actorTouchBounds:
        return state.copyWith(actorTouchBounds: enabled);
    }
  }
}
