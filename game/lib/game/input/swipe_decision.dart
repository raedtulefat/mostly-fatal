enum SwipeDecision {
  left,
  right,
  up,
  down,
}

extension SwipeDecisionX on SwipeDecision {
  String get debugName {
    switch (this) {
      case SwipeDecision.left:
        return "left";
      case SwipeDecision.right:
        return "right";
      case SwipeDecision.up:
        return "up";
      case SwipeDecision.down:
        return "down";
    }
  }
}
