enum CardCategory {
  enemy,
  consumable,
  gear,
}

extension CardCategoryDisplay on CardCategory {
  String get displayName {
    switch (this) {
      case CardCategory.enemy:
        return "Enemy";
      case CardCategory.consumable:
        return "Consumable";
      case CardCategory.gear:
        return "Gear";
    }
  }
}
