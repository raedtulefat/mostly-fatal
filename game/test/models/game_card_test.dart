import "package:flutter_test/flutter_test.dart";

import "package:mostly_fatal/game/models/models.dart";

void main() {
  test("GameCard.displayText matches required format", () {
    expect(
      const GameCard(id: "rat", category: CardCategory.enemy, name: "Rat")
          .displayText,
      "Enemy: Rat",
    );

    expect(
      const GameCard(
        id: "potion",
        category: CardCategory.consumable,
        name: "Health Potion",
      ).displayText,
      "Consumable: Health Potion",
    );

    expect(
      const GameCard(id: "sword", category: CardCategory.gear, name: "Sword")
          .displayText,
      "Gear: Sword",
    );
  });
}
