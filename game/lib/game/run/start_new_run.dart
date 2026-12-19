import "package:mostly_fatal/game/cards/card_draw_service.dart";
import "package:mostly_fatal/game/run/gameplay_constants.dart";
import "package:mostly_fatal/game/run/run_state.dart";

RunState startNewRun({
  required CardDrawService drawService,
}) {
  final current = drawService.drawNextCard();
  final next = drawService.drawNextCard();

  return RunState(
    hp: GameplayConstants.startingHp,
    maxHp: GameplayConstants.maxHp,
    turn: 1,
    currentCard: current,
    currentInstanceId: 1,
    nextCard: next,
    nextInstanceId: 2,
    inventory: const [],
    ratHp: GameplayConstants.ratMaxHp,
    ratMaxHp: GameplayConstants.ratMaxHp,
    defendNextRatAttack: false,
  );
}
