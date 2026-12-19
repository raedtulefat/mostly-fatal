import "dart:math" as math;

import "package:mostly_fatal/game/input/swipe_decision.dart";

SwipeDecision? decisionForSwipeDelta({
  required double dx,
  required double dy,
  required double threshold,
}) {
  final ax = dx.abs();
  final ay = dy.abs();

  if (math.max(ax, ay) < threshold) {
    return null;
  }

  if (ax >= ay) {
    return dx >= 0 ? SwipeDecision.right : SwipeDecision.left;
  }

  // y+ is down in Flutter local coords.
  return dy >= 0 ? SwipeDecision.down : SwipeDecision.up;
}
