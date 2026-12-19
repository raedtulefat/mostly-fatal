import "package:flutter_test/flutter_test.dart";

import "package:mostly_fatal/game/input/swipe_decision.dart";
import "package:mostly_fatal/game/input/swipe_threshold.dart";

void main() {
  test("decisionForSwipeDelta returns null below threshold", () {
    expect(decisionForSwipeDelta(dx: 9, dy: 0, threshold: 10), isNull);
    expect(decisionForSwipeDelta(dx: -9, dy: 0, threshold: 10), isNull);
    expect(decisionForSwipeDelta(dx: 0, dy: 9, threshold: 10), isNull);
    expect(decisionForSwipeDelta(dx: 0, dy: -9, threshold: 10), isNull);
  });

  test("decisionForSwipeDelta returns left/right/up/down past threshold", () {
    expect(
      decisionForSwipeDelta(dx: 10, dy: 0, threshold: 10),
      SwipeDecision.right,
    );
    expect(
      decisionForSwipeDelta(dx: -10, dy: 0, threshold: 10),
      SwipeDecision.left,
    );
    expect(
      decisionForSwipeDelta(dx: 0, dy: -10, threshold: 10),
      SwipeDecision.up,
    );
    expect(
      decisionForSwipeDelta(dx: 0, dy: 10, threshold: 10),
      SwipeDecision.down,
    );
  });
}
