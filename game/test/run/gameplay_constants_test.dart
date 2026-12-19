import "package:flutter_test/flutter_test.dart";

import "package:mostly_fatal/game/run/gameplay_constants.dart";

void main() {
  test("GameplayConstants has expected MVP values", () {
    expect(GameplayConstants.startingHp, 10);
    expect(GameplayConstants.maxHp, 10);
    expect(GameplayConstants.ratMaxHp, 6);
    expect(GameplayConstants.ratAttackDamage, 1);
    expect(GameplayConstants.playerBaseAttackDamage, 1);
    expect(GameplayConstants.potionHeal, 3);
  });
}
