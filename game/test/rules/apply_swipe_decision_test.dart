import "package:flutter_test/flutter_test.dart";

import "package:mostly_fatal/game/cards/card_catalog.dart";
import "package:mostly_fatal/game/input/swipe_decision.dart";
import "package:mostly_fatal/game/rules/apply_swipe_decision.dart";
import "package:mostly_fatal/game/run/gameplay_constants.dart";
import "package:mostly_fatal/game/run/run_state.dart";

void main() {
  const base = RunState(
    hp: 10,
    maxHp: 10,
    turn: 1,
    currentCard: CardCatalog.consumableHealthPotion,
    currentInstanceId: 1,
    nextCard: CardCatalog.gearSword,
    nextInstanceId: 2,
    inventory: [],
    ratHp: GameplayConstants.ratMaxHp,
    ratMaxHp: GameplayConstants.ratMaxHp,
    defendNextRatAttack: false,
  );

  test("Health potion: right=drink heals but capped at maxHp", () {
    const injured = RunState(
      hp: 9,
      maxHp: 10,
      turn: 1,
      currentCard: CardCatalog.consumableHealthPotion,
      currentInstanceId: 1,
      nextCard: CardCatalog.gearSword,
      nextInstanceId: 2,
      inventory: [],
      ratHp: GameplayConstants.ratMaxHp,
      ratMaxHp: GameplayConstants.ratMaxHp,
      defendNextRatAttack: false,
    );

    final next = applySwipeDecision(
      state: injured,
      card: CardCatalog.consumableHealthPotion,
      decision: SwipeDecision.right,
    );

    expect(next.hp, 10);
  });

  test("Health potion: left=discard does nothing", () {
    const injured = RunState(
      hp: 4,
      maxHp: 10,
      turn: 1,
      currentCard: CardCatalog.consumableHealthPotion,
      currentInstanceId: 1,
      nextCard: CardCatalog.gearSword,
      nextInstanceId: 2,
      inventory: [],
      ratHp: GameplayConstants.ratMaxHp,
      ratMaxHp: GameplayConstants.ratMaxHp,
      defendNextRatAttack: false,
    );

    final next = applySwipeDecision(
      state: injured,
      card: CardCatalog.consumableHealthPotion,
      decision: SwipeDecision.left,
    );

    expect(next.hp, 4);
  });

  test("Health potion: down=stash adds to inventory (no immediate heal)", () {
    const injured = RunState(
      hp: 4,
      maxHp: 10,
      turn: 1,
      currentCard: CardCatalog.consumableHealthPotion,
      currentInstanceId: 1,
      nextCard: CardCatalog.gearSword,
      nextInstanceId: 2,
      inventory: [],
      ratHp: GameplayConstants.ratMaxHp,
      ratMaxHp: GameplayConstants.ratMaxHp,
      defendNextRatAttack: false,
    );

    final next = applySwipeDecision(
      state: injured,
      card: CardCatalog.consumableHealthPotion,
      decision: SwipeDecision.down,
    );

    expect(next.hp, 4);
    expect(next.inventory.length, 1);
  });

  test("Health potion: up=throw applies effect to rat (heals)", () {
    const baseState = RunState(
      hp: 10,
      maxHp: 10,
      turn: 1,
      currentCard: CardCatalog.consumableHealthPotion,
      currentInstanceId: 1,
      nextCard: CardCatalog.gearSword,
      nextInstanceId: 2,
      inventory: [],
      ratHp: GameplayConstants.ratMaxHp,
      ratMaxHp: GameplayConstants.ratMaxHp,
      defendNextRatAttack: false,
    );

    final next = applySwipeDecision(
      state: baseState,
      card: CardCatalog.consumableHealthPotion,
      decision: SwipeDecision.up,
    );

    expect(
      next.ratHp,
      GameplayConstants.ratMaxHp,
    );
  });
  test("Gear sword: down=stash adds to inventory", () {
    final next = applySwipeDecision(
      state: base,
      card: CardCatalog.gearSword,
      decision: SwipeDecision.down,
    );

    expect(next.inventory.length, 1);
    expect(next.hasSword, isTrue);
  });

  test("Gear shield: down=stash adds to inventory", () {
    final next = applySwipeDecision(
      state: base,
      card: CardCatalog.gearShield,
      decision: SwipeDecision.down,
    );

    expect(next.inventory.length, 1);
    expect(next.hasShield, isTrue);
  });

  test("Gear sword: up=attack reduces rat hp", () {
    final next = applySwipeDecision(
      state: base,
      card: CardCatalog.gearSword,
      decision: SwipeDecision.up,
    );

    expect(next.ratHp, GameplayConstants.ratMaxHp - 1);
  });

  test("Gear shield: up=defend sets defendNextRatAttack", () {
    final next = applySwipeDecision(
      state: base,
      card: CardCatalog.gearShield,
      decision: SwipeDecision.up,
    );

    expect(next.defendNextRatAttack, isTrue);
  });

  test("Inventory is capped", () {
    final cappedState = base.copyWith(
      inventory: List.filled(kMaxInventoryCards, CardCatalog.gearSword),
    );

    final next = applySwipeDecision(
      state: cappedState,
      card: CardCatalog.gearShield,
      decision: SwipeDecision.down,
    );

    expect(next.inventory.length, kMaxInventoryCards);
  });
}
