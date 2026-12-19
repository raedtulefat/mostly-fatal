import "dart:math";

import "package:flutter_test/flutter_test.dart";

import "package:mostly_fatal/game/cards/card_catalog.dart";
import "package:mostly_fatal/game/cards/card_draw_service.dart";
import "package:mostly_fatal/game/rules/advance_turn.dart";
import "package:mostly_fatal/game/run/gameplay_constants.dart";
import "package:mostly_fatal/game/run/run_state.dart";

void main() {
  test("advanceTurn increments turn and shifts next->current when alive", () {
    final svc = CardDrawService(random: Random(1));
    final state = RunState(
      hp: 10,
      maxHp: 10,
      turn: 1,
      currentCard: CardCatalog.consumableHealthPotion,
      currentInstanceId: 1,
      nextCard: CardCatalog.gearSword,
      nextInstanceId: 2,
      inventory: const [],
      ratHp: GameplayConstants.ratMaxHp,
      ratMaxHp: GameplayConstants.ratMaxHp,
      defendNextRatAttack: false,
    );

    final next = advanceTurn(state: state, drawService: svc);

    expect(next.turn, 2);
    expect(next.currentCard.id, state.nextCard.id);
    expect(next.nextCard.id, isNotEmpty);
  });

  test("advanceTurn does not increment turn when dead", () {
    final svc = CardDrawService(random: Random(1));
    final state = RunState(
      hp: 0,
      maxHp: 10,
      turn: 7,
      currentCard: CardCatalog.consumableHealthPotion,
      currentInstanceId: 1,
      nextCard: CardCatalog.gearSword,
      nextInstanceId: 2,
      inventory: const [],
      ratHp: GameplayConstants.ratMaxHp,
      ratMaxHp: GameplayConstants.ratMaxHp,
      defendNextRatAttack: false,
    );

    final next = advanceTurn(state: state, drawService: svc);

    expect(next.turn, 7);
    expect(next.currentCard.id, state.currentCard.id);
    expect(next.nextCard.id, state.nextCard.id);
  });
}
