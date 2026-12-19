import "package:flutter_test/flutter_test.dart";

import "package:mostly_fatal/game/cards/card_catalog.dart";
import "package:mostly_fatal/game/run/gameplay_constants.dart";
import "package:mostly_fatal/game/run/run_state.dart";

void main() {
  test("RunState.hasSword/hasShield reflect inventory contents", () {
    final state = RunState(
      hp: 10,
      maxHp: 10,
      turn: 1,
      currentCard: CardCatalog.consumableHealthPotion,
      currentInstanceId: 1,
      nextCard: CardCatalog.gearSword,
      nextInstanceId: 2,
      inventory: const [
        CardCatalog.gearSword,
        CardCatalog.gearShield,
      ],
      ratHp: GameplayConstants.ratMaxHp,
      ratMaxHp: GameplayConstants.ratMaxHp,
      defendNextRatAttack: false,
    );

    expect(state.hasSword, isTrue);
    expect(state.hasShield, isTrue);
  });
}
