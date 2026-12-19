import "dart:math";

import "package:flutter_test/flutter_test.dart";

import "package:mostly_fatal/game/cards/card_draw_service.dart";

void main() {
  test("drawNextCard returns a GameCard and never null", () {
    final svc = CardDrawService(random: Random(1));

    final a = svc.drawNextCard();
    final b = svc.drawNextCard();

    expect(a.id, isNotEmpty);
    expect(b.id, isNotEmpty);
  });

  test("drawNextCard avoids returning the same id twice in a row", () {
    final svc = CardDrawService(random: Random(2));

    final a = svc.drawNextCard();
    final b = svc.drawNextCard();

    expect(b.id, isNot(equals(a.id)));
  });
}
