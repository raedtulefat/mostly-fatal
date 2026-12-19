import "package:flutter/foundation.dart";

import "package:mostly_fatal/game/cards/card_draw_service.dart";
import "package:mostly_fatal/game/input/swipe_decision.dart";
import "package:mostly_fatal/game/rules/apply_swipe_decision.dart";
import "package:mostly_fatal/game/rules/enemy_turn.dart";
import "package:mostly_fatal/game/run/run_state.dart";
import "package:mostly_fatal/game/run/start_new_run.dart" as run_init;

class GameController {
  GameController({CardDrawService? drawService})
      : _drawService = drawService ?? CardDrawService();

  final CardDrawService _drawService;
  int _instanceCounter = 0;
  final ValueNotifier<RunState?> _runState = ValueNotifier<RunState?>(null);

  ValueListenable<RunState?> get runStateListenable => _runState;

  RunState? get runState => _runState.value;

  int _nextInstanceId() => ++_instanceCounter;

  void startNewRun() {
    _instanceCounter = 0;
    final base = run_init.startNewRun(drawService: _drawService);
    _runState.value = base.copyWith(
      currentInstanceId: _nextInstanceId(),
      nextInstanceId: _nextInstanceId(),
    );
  }

  void restartRun() {
    startNewRun();
  }

  void resolveCurrentCard(SwipeDecision decision) {
    resolveCardAtIndex(index: 0, decision: decision);
  }

  void resolveCardAtIndex(
      {required int index, required SwipeDecision decision}) {
    final state = _runState.value;
    if (state == null) {
      return;
    }

    final chosenCard = index == 0 ? state.currentCard : state.nextCard;

    final afterDecision = applySwipeDecision(
      state: state,
      card: chosenCard,
      decision: decision,
    );

    if (afterDecision.isDead) {
      _runState.value = afterDecision;
      return;
    }

    // Replace only the swiped card; the other card remains.
    if (index == 0) {
      final newCurrent = _drawService.drawNextCard();
      final afterPlayer = afterDecision.copyWith(
        turn: afterDecision.turn + 1,
        currentCard: newCurrent,
        currentInstanceId: _nextInstanceId(),
        nextCard: state.nextCard,
        nextInstanceId: state.nextInstanceId,
      );
      _runState.value = applyEnemyTurn(state: afterPlayer);
      return;
    }

    final current = state.currentCard;
    final next = _drawService.drawNextCard();
    final afterPlayer = afterDecision.copyWith(
      turn: afterDecision.turn + 1,
      currentCard: current,
      currentInstanceId: state.currentInstanceId,
      nextCard: next,
      nextInstanceId: _nextInstanceId(),
    );
    _runState.value = applyEnemyTurn(state: afterPlayer);
  }

  void resolveInventoryCard({
    required int inventoryIndex,
    required SwipeDecision decision,
  }) {
    final state = _runState.value;
    if (state == null) {
      return;
    }
    if (inventoryIndex < 0 || inventoryIndex >= state.inventory.length) {
      return;
    }

    final card = state.inventory[inventoryIndex];

    final afterDecision = applySwipeDecision(
      state: state,
      card: card,
      decision: decision,
    );

    // Inventory cards stay in inventory (MVP).
    final afterFixed = afterDecision.copyWith(inventory: state.inventory);

    if (afterFixed.isDead) {
      _runState.value = afterFixed;
      return;
    }

    final afterPlayer = afterFixed.copyWith(turn: afterFixed.turn + 1);
    _runState.value = applyEnemyTurn(state: afterPlayer);
  }
}
