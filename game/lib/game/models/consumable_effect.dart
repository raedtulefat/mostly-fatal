enum ConsumableEffectKind {
  hpDelta,
}

class ConsumableEffect {
  const ConsumableEffect({
    required this.kind,
    required this.amount,
  });

  final ConsumableEffectKind kind;

  /// Positive heals, negative harms.
  final int amount;
}
