import "package:flutter_test/flutter_test.dart";

import "package:mostly_fatal/game/cards/card_catalog.dart";
import "package:mostly_fatal/game/run/gameplay_constants.dart";
import "package:mostly_fatal/game/run/run_state.dart";

void main() {
  test("RunState.copyWith updates fields immutably", () {
    const start = RunState(
      hp: 10,
      maxHp: 10,
      turn: 1,
      currentCard: CardCatalog.consumableHealthPotion,
      currentInstanceId: 1,
      nextCard: CardCatalog.gearSword,
      nextInstanceId: 2,
      inventory: [],
      ratHp: GameplayConstants.ratMaxHp,
      ratMaxHp: GameplayConstants.ratMaxHp,
      defendNextRatAttack: false,
    );

    final next = start.copyWith(
      hp: 3,
      inventory: [CardCatalog.gearSword],
    );

    expect(start.hp, 10);
    expect(start.hasSword, isFalse);

    expect(next.hp, 3);
    expect(next.hasSword, isTrue);
    expect(next.maxHp, 10);
    expect(next.turn, 1);
  });

  test("RunState.isDead is true when hp <= 0", () {
    const s = RunState(
      hp: 0,
      maxHp: 10,
      turn: 1,
      currentCard: CardCatalog.consumableHealthPotion,
      currentInstanceId: 1,
      nextCard: CardCatalog.gearSword,
      nextInstanceId: 2,
      inventory: [],
      ratHp: GameplayConstants.ratMaxHp,
      ratMaxHp: GameplayConstants.ratMaxHp,
      defendNextRatAttack: false,
    );

    expect(s.isDead, isTrue);
  });
}
