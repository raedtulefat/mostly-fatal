import "dart:math" as math;

import "package:mostly_fatal/game/run/gameplay_constants.dart";
import "package:mostly_fatal/game/run/run_state.dart";

RunState applyEnemyTurn({required RunState state}) {
  if (state.isDead) {
    return state;
  }
  if (state.isRatDead) {
    return state.copyWith(defendNextRatAttack: false);
  }

  // Rat can only attack.
  var damage = GameplayConstants.ratAttackDamage;

  // Passive mitigation if you have a shield in inventory.
  if (state.hasShield) {
    damage -= 1;
  }
  damage = math.max(0, damage);

  // Active defend overrides.
  if (state.defendNextRatAttack) {
    damage = 0;
  }

  final nextHp = state.hp - damage;
  return state.copyWith(
    hp: nextHp,
    defendNextRatAttack: false,
  );
}
