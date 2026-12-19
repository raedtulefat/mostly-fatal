import "dart:math" as math;

import "package:mostly_fatal/game/input/swipe_decision.dart";
import "package:mostly_fatal/game/models/models.dart";
import "package:mostly_fatal/game/run/gameplay_constants.dart";
import "package:mostly_fatal/game/run/run_state.dart";

const int kMaxInventoryCards = 2;

RunState applySwipeDecision({
  required RunState state,
  required GameCard card,
  required SwipeDecision decision,
}) {
  switch (card.category) {
    case CardCategory.enemy:
      // Enemy cards are not currently used (rat is a HUD enemy).
      return state;
    case CardCategory.consumable:
      return _applyConsumable(state: state, card: card, decision: decision);
    case CardCategory.gear:
      return _applyGear(state: state, card: card, decision: decision);
  }
}

RunState _applyConsumable({
  required RunState state,
  required GameCard card,
  required SwipeDecision decision,
}) {
  final effect = card.consumableEffect;

  // Right = consume on yourself.
  if (decision == SwipeDecision.right) {
    if (effect == null) {
      return state;
    }
    return _applyConsumableEffectToPlayer(state: state, effect: effect);
  }

  // Up = throw at the enemy.
  if (decision == SwipeDecision.up) {
    if (effect == null || state.isRatDead) {
      return state;
    }
    return _applyConsumableEffectToRat(state: state, effect: effect);
  }

  // Down = stash in inventory.
  if (decision == SwipeDecision.down) {
    if (state.inventory.length >= kMaxInventoryCards) {
      return state;
    }
    final nextInventory = List<GameCard>.from(state.inventory)..add(card);
    return state.copyWith(inventory: nextInventory);
  }

  // Left (and any other) = discard.
  return state;
}

RunState _applyConsumableEffectToPlayer({
  required RunState state,
  required ConsumableEffect effect,
}) {
  switch (effect.kind) {
    case ConsumableEffectKind.hpDelta:
      final nextHp = (state.hp + effect.amount).clamp(0, state.maxHp);
      return state.copyWith(hp: nextHp);
  }
}

RunState _applyConsumableEffectToRat({
  required RunState state,
  required ConsumableEffect effect,
}) {
  switch (effect.kind) {
    case ConsumableEffectKind.hpDelta:
      final nextHp = (state.ratHp + effect.amount).clamp(0, state.ratMaxHp);
      return state.copyWith(ratHp: nextHp);
  }
}

RunState _applyGear({
  required RunState state,
  required GameCard card,
  required SwipeDecision decision,
}) {
  // Down = stash into inventory.
  if (decision == SwipeDecision.down) {
    if (state.inventory.length >= kMaxInventoryCards) {
      return state;
    }

    // MVP: only stash weapons/shields for now.
    if (card.id != "gear_sword" && card.id != "gear_shield") {
      return state;
    }

    final nextInventory = List<GameCard>.from(state.inventory)..add(card);
    return state.copyWith(inventory: nextInventory);
  }

  // Up = engage the rat.
  if (decision == SwipeDecision.up) {
    if (state.isRatDead) {
      return state;
    }

    switch (card.id) {
      case "gear_sword":
        final dmg = _playerAttackDamage(state);
        final nextHp = math.max(0, state.ratHp - dmg);
        return state.copyWith(ratHp: nextHp);
      case "gear_shield":
        return state.copyWith(defendNextRatAttack: true);
    }

    return state;
  }

  // Left/right = ignore.
  return state;
}

int _playerAttackDamage(RunState state) {
  var damage = GameplayConstants.playerBaseAttackDamage;
  if (state.hasSword) {
    damage += 1;
  }
  return math.max(1, damage);
}
