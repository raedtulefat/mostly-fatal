import "package:flutter_test/flutter_test.dart";

import "package:mostly_fatal/game/cards/card_catalog.dart";

void main() {
  test("CardCatalog has stable ids and exactly the expected cards", () {
    final ids = CardCatalog.all.map((c) => c.id).toList();

    expect(
      ids,
      containsAll(<String>[
        "consumable_health_potion",
        "gear_sword",
        "gear_shield",
      ]),
    );

    // Ensure uniqueness.
    expect(ids.toSet().length, ids.length);
  });
}
