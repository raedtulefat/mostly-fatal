import "package:flutter_test/flutter_test.dart";

import "package:mostly_fatal/game/input/swipe_decision.dart";

void main() {
  test("SwipeDecision.debugName", () {
    expect(SwipeDecision.left.debugName, "left");
    expect(SwipeDecision.right.debugName, "right");
  });
}
