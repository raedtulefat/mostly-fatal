import "card_category.dart";
import "consumable_effect.dart";

class GameCard {
  const GameCard({
    required this.id,
    required this.category,
    required this.name,
    this.consumableEffect,
  });

  final String id;
  final CardCategory category;
  final String name;

  /// Optional effect for consumable cards.
  final ConsumableEffect? consumableEffect;

  String get displayText => "${category.displayName}: $name";
}
