import "package:mostly_fatal/game/models/models.dart";

/// In-code card catalog for MVP playtests (no assets/JSON yet).
class CardCatalog {
  static const GameCard consumableHealthPotion = GameCard(
    id: "consumable_health_potion",
    category: CardCategory.consumable,
    name: "Health Potion",
    consumableEffect: ConsumableEffect(
      kind: ConsumableEffectKind.hpDelta,
      amount: 3,
    ),
  );

  static const GameCard gearSword = GameCard(
    id: "gear_sword",
    category: CardCategory.gear,
    name: "Sword",
  );

  static const GameCard gearShield = GameCard(
    id: "gear_shield",
    category: CardCategory.gear,
    name: "Shield",
  );

  static const List<GameCard> all = <GameCard>[
    consumableHealthPotion,
    gearSword,
    gearShield,
  ];
}
