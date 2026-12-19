import "package:mostly_fatal/game/cards/card_draw_service.dart";
import "package:mostly_fatal/game/run/run_state.dart";

RunState advanceTurn({
  required RunState state,
  required CardDrawService drawService,
}) {
  // If dead, do not advance.
  if (state.isDead) {
    return state;
  }

  final newNext = drawService.drawNextCard();

  return state.copyWith(
    turn: state.turn + 1,
    currentCard: state.nextCard,
    nextCard: newNext,
  );
}
