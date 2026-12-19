import "dart:math";

import "package:flutter_test/flutter_test.dart";

import "package:mostly_fatal/game/cards/card_draw_service.dart";
import "package:mostly_fatal/game/run/gameplay_constants.dart";
import "package:mostly_fatal/game/run/start_new_run.dart";

void main() {
  test("startNewRun initializes run state with current+next drawn", () {
    final state = startNewRun(
      drawService: CardDrawService(random: Random(1)),
    );

    expect(state.hp, GameplayConstants.startingHp);
    expect(state.maxHp, GameplayConstants.maxHp);
    expect(state.turn, 1);
    expect(state.inventory, isEmpty);
    expect(state.hasSword, isFalse);
    expect(state.hasShield, isFalse);
    expect(state.isDead, isFalse);

    expect(state.ratHp, GameplayConstants.ratMaxHp);
    expect(state.ratMaxHp, GameplayConstants.ratMaxHp);
    expect(state.defendNextRatAttack, isFalse);

    expect(state.currentCard.id, isNotEmpty);
    expect(state.nextCard.id, isNotEmpty);
  });
}
