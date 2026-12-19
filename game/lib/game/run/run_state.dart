import "package:mostly_fatal/game/models/models.dart";

class RunState {
  const RunState({
    required this.hp,
    required this.maxHp,
    required this.turn,
    required this.currentCard,
    required this.currentInstanceId,
    required this.nextCard,
    required this.nextInstanceId,
    required this.inventory,
    required this.ratHp,
    required this.ratMaxHp,
    required this.defendNextRatAttack,
  });

  final int hp;
  final int maxHp;
  final int turn;
  final GameCard currentCard;
  final int currentInstanceId;
  final GameCard nextCard;
  final int nextInstanceId;

  /// Simple MVP inventory.
  final List<GameCard> inventory;

  /// Single-enemy MVP: Rat.
  final int ratHp;
  final int ratMaxHp;

  /// Set to true when the player chooses to defend; consumed on the next rat
  /// attack.
  final bool defendNextRatAttack;

  bool get isDead => hp <= 0;

  bool get isRatDead => ratHp <= 0;

  bool get hasSword => inventory.any((c) => c.id == "gear_sword");

  bool get hasShield => inventory.any((c) => c.id == "gear_shield");

  RunState copyWith({
    int? hp,
    int? maxHp,
    int? turn,
    GameCard? currentCard,
    int? currentInstanceId,
    GameCard? nextCard,
    int? nextInstanceId,
    List<GameCard>? inventory,
    int? ratHp,
    int? ratMaxHp,
    bool? defendNextRatAttack,
  }) {
    return RunState(
      hp: hp ?? this.hp,
      maxHp: maxHp ?? this.maxHp,
      turn: turn ?? this.turn,
      currentCard: currentCard ?? this.currentCard,
      currentInstanceId: currentInstanceId ?? this.currentInstanceId,
      nextCard: nextCard ?? this.nextCard,
      nextInstanceId: nextInstanceId ?? this.nextInstanceId,
      inventory: inventory ?? this.inventory,
      ratHp: ratHp ?? this.ratHp,
      ratMaxHp: ratMaxHp ?? this.ratMaxHp,
      defendNextRatAttack: defendNextRatAttack ?? this.defendNextRatAttack,
    );
  }
}
