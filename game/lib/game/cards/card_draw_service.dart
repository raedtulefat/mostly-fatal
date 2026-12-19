import "dart:math";

import "package:mostly_fatal/game/cards/card_catalog.dart";
import "package:mostly_fatal/game/models/models.dart";

class CardDrawService {
  CardDrawService({Random? random}) : _random = random ?? Random();

  final Random _random;
  String? _lastId;

  GameCard drawNextCard() {
    final cards = CardCatalog.all;
    if (cards.isEmpty) {
      throw StateError("CardCatalog.all is empty");
    }

    if (cards.length == 1) {
      _lastId = cards.first.id;
      return cards.first;
    }

    GameCard picked;
    do {
      picked = cards[_random.nextInt(cards.length)];
    } while (picked.id == _lastId);

    _lastId = picked.id;
    return picked;
  }
}
