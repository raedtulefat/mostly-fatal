import "dart:math";

import "package:flutter_test/flutter_test.dart";

import "package:mostly_fatal/game/cards/card_draw_service.dart";
import "package:mostly_fatal/game/game_controller.dart";
import "package:mostly_fatal/game/input/swipe_decision.dart";

void main() {
  test("GameController exposes reactive RunState and actions", () {
    final controller = GameController(
      drawService: CardDrawService(random: Random(1)),
    );

    expect(controller.runState, isNull);

    controller.startNewRun();
    final s1 = controller.runState;
    expect(s1, isNotNull);
    expect(controller.runStateListenable.value, isNotNull);

    // Resolve one card; should update state.
    controller.resolveCurrentCard(SwipeDecision.right);
    final s2 = controller.runState;
    expect(s2, isNotNull);
    expect(s2!.turn, greaterThanOrEqualTo(1));

    controller.restartRun();
    final s3 = controller.runState;
    expect(s3, isNotNull);
    expect(s3!.turn, 1);
  });

  test("GameController can resolve the right card (index 1)", () {
    final controller = GameController(
      drawService: CardDrawService(random: Random(3)),
    );

    controller.startNewRun();
    final before = controller.runState!;

    controller.resolveCardAtIndex(index: 1, decision: SwipeDecision.right);
    final after = controller.runState!;

    expect(after.turn, greaterThan(before.turn));
    expect(after.currentCard.id, isNotEmpty);
    expect(after.nextCard.id, isNotEmpty);
  });
}
