import 'package:meta/meta.dart';

@immutable
class DebugUiState {
  const DebugUiState({
    this.grid = false,
    this.floorHighlights = false,
    this.wallHighlights = false,
    this.walkables = false,
    this.tileInfo = false,
    this.infoText = false,
    this.healthBars = false,
    this.playerTileHighlight = false,
    this.renderCounter = false,
    this.pathFinder = false,
    this.gameLogs = false,
    this.gameboardOutline = false,
    this.screenTiles = false,
    this.actorTouchBounds = false,
  });

  final bool grid;
  final bool floorHighlights;
  final bool wallHighlights;
  final bool walkables;
  final bool tileInfo;
  final bool infoText;
  final bool healthBars;
  final bool playerTileHighlight;
  final bool renderCounter;
  final bool pathFinder;
  final bool gameLogs;
  final bool gameboardOutline;
  final bool screenTiles;
  final bool actorTouchBounds;

  static const DebugUiState allEnabled = DebugUiState(
    grid: true,
    floorHighlights: true,
    wallHighlights: true,
    walkables: true,
    tileInfo: true,
    infoText: true,
    healthBars: true,
    playerTileHighlight: true,
    renderCounter: true,
    pathFinder: true,
    gameLogs: true,
    gameboardOutline: true,
    screenTiles: true,
    actorTouchBounds: true,
  );

  bool get anyEnabled =>
      grid ||
      floorHighlights ||
      wallHighlights ||
      walkables ||
      tileInfo ||
      infoText ||
      healthBars ||
      playerTileHighlight ||
      renderCounter ||
      pathFinder ||
      gameLogs ||
      gameboardOutline ||
      screenTiles ||
      actorTouchBounds;

  DebugUiState copyWith({
    bool? grid,
    bool? floorHighlights,
    bool? wallHighlights,
    bool? walkables,
    bool? tileInfo,
    bool? infoText,
    bool? healthBars,
    bool? playerTileHighlight,
    bool? renderCounter,
    bool? pathFinder,
    bool? gameLogs,
    bool? gameboardOutline,
    bool? screenTiles,
    bool? actorTouchBounds,
  }) {
    return DebugUiState(
      grid: grid ?? this.grid,
      floorHighlights: floorHighlights ?? this.floorHighlights,
      wallHighlights: wallHighlights ?? this.wallHighlights,
      walkables: walkables ?? this.walkables,
      tileInfo: tileInfo ?? this.tileInfo,
      infoText: infoText ?? this.infoText,
      healthBars: healthBars ?? this.healthBars,
      playerTileHighlight: playerTileHighlight ?? this.playerTileHighlight,
      renderCounter: renderCounter ?? this.renderCounter,
      pathFinder: pathFinder ?? this.pathFinder,
      gameLogs: gameLogs ?? this.gameLogs,
      gameboardOutline: gameboardOutline ?? this.gameboardOutline,
      screenTiles: screenTiles ?? this.screenTiles,
      actorTouchBounds: actorTouchBounds ?? this.actorTouchBounds,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is DebugUiState &&
        other.grid == grid &&
        other.floorHighlights == floorHighlights &&
        other.wallHighlights == wallHighlights &&
        other.walkables == walkables &&
        other.tileInfo == tileInfo &&
        other.infoText == infoText &&
        other.healthBars == healthBars &&
        other.playerTileHighlight == playerTileHighlight &&
        other.renderCounter == renderCounter &&
        other.pathFinder == pathFinder &&
        other.gameLogs == gameLogs &&
        other.gameboardOutline == gameboardOutline &&
        other.screenTiles == screenTiles &&
        other.actorTouchBounds == actorTouchBounds;
  }

  @override
  int get hashCode => Object.hash(
        grid,
        floorHighlights,
        wallHighlights,
        walkables,
        tileInfo,
        infoText,
        healthBars,
        playerTileHighlight,
        renderCounter,
        pathFinder,
        gameLogs,
        gameboardOutline,
        screenTiles,
        actorTouchBounds,
      );
}

enum DebugUiLayer {
  grid,
  floorHighlights,
  wallHighlights,
  walkables,
  tileInfo,
  infoText,
  healthBars,
  playerTileHighlight,
  renderCounter,
  pathFinder,
  gameLogs,
  gameboardOutline,
  screenTiles,
  actorTouchBounds,
}
