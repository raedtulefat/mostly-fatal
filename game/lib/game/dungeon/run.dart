import 'dart:math' as math;

import 'deck.dart';

enum Outcome { playing, defeat, victory, bonusVictory }

enum MoveKind { equip, heal, barehanded, attack, equipAndAttack, flee }

/// A move identifies the actual cards, never their current screen positions.
/// Both parts of an equip-and-attack are checked before either card is used.
class Move {
  const Move._(this.kind, this.target, [this.newWeapon]);
  const Move.equip(DungeonCard card) : this._(MoveKind.equip, card);
  const Move.heal(DungeonCard card) : this._(MoveKind.heal, card);
  const Move.barehanded(DungeonCard card) : this._(MoveKind.barehanded, card);
  const Move.attack(DungeonCard card) : this._(MoveKind.attack, card);
  const Move.combo(DungeonCard weapon, DungeonCard monster)
    : this._(MoveKind.equipAndAttack, monster, weapon);
  const Move.flee() : this._(MoveKind.flee, null);

  final MoveKind kind;
  final DungeonCard? target;
  final DungeonCard? newWeapon;

  int get cost => switch (kind) {
    MoveKind.flee => 0,
    MoveKind.equipAndAttack => 2,
    _ => 1,
  };

  bool get isFight => switch (kind) {
    MoveKind.barehanded || MoveKind.attack || MoveKind.equipAndAttack => true,
    _ => false,
  };
}

enum Blocked {
  finished,
  finalRoom,
  alreadyPlayed,
  fledLastRoom,
  missingCard,
  wrongType,
  noWeapon,
  tooStrong,
  needTwoMoves,
}

/// One immutable position. Empty spaces stay put until a new room is dealt.
class DungeonRun {
  static const maxHp = 20;
  static const roomSize = 4;

  factory DungeonRun.start(Iterable<DungeonCard> order) {
    final cards = order.toList(growable: false);
    if (cards.length != DungeonCard.deck.length ||
        !cards.toSet().containsAll(DungeonCard.deck)) {
      throw ArgumentError('A run needs every dungeon card exactly once.');
    }
    return DungeonRun._deal(cards, hp: maxHp, number: 1);
  }

  static DungeonRun _deal(
    List<DungeonCard> cards, {
    required int hp,
    required int number,
    DungeonCard? weapon,
    DungeonCard? lastKill,
    bool fled = false,
    int flees = 0,
  }) {
    assert(cards.length >= roomSize || cards.length == 2);
    return DungeonRun._(
      hp: hp,
      number: number,
      draw: List.unmodifiable(cards.skip(roomSize)),
      slots: List.unmodifiable(cards.take(roomSize)),
      weapon: weapon,
      lastKill: lastKill,
      fledLastRoom: fled,
      flees: flees,
    );
  }

  const DungeonRun._({
    required this.hp,
    required this.number,
    required this.draw,
    required this.slots,
    required this.weapon,
    required this.lastKill,
    required this.fledLastRoom,
    required this.flees,
    this.healUsed = false,
    this.lastCard,
    this.bonus = 0,
  });

  final int hp;
  final int number;
  final List<DungeonCard> draw;
  final List<DungeonCard?> slots;
  final DungeonCard? weapon;
  final DungeonCard? lastKill;
  final bool fledLastRoom;
  final int flees;
  final bool healUsed;
  final DungeonCard? lastCard;
  final int bonus;

  Iterable<DungeonCard> get cards => slots.whereType<DungeonCard>();
  bool get isFinalRoom => slots.length < roomSize;
  int get limit => isFinalRoom ? slots.length : roomSize - 1;
  int get played => slots.length - cards.length;
  int get movesLeft => limit - played;
  int get resolved => DungeonCard.deck.length - draw.length - cards.length;
  int get cleared => number - 1 + (won ? 1 : 0);

  Outcome get outcome {
    // Defeat takes precedence even if the last attack emptied the room.
    if (hp <= 0) return Outcome.defeat;
    if (draw.isNotEmpty || cards.isNotEmpty) return Outcome.playing;
    return bonus == 0 ? Outcome.victory : Outcome.bonusVictory;
  }

  bool get finished => outcome != Outcome.playing;
  bool get won => finished && hp > 0;
  int get monsterPenalty => [...cards, ...draw]
      .where((card) => card.kind == Encounter.monster)
      .fold(0, (sum, card) => sum + card.power);
  int? get score => switch (outcome) {
    Outcome.playing => null,
    Outcome.defeat => hp - monsterPenalty,
    Outcome.victory || Outcome.bonusVictory => hp + bonus,
  };

  Blocked? blocked(Move move) {
    if (finished) return Blocked.finished;
    if (move.kind == MoveKind.flee) {
      if (isFinalRoom) return Blocked.finalRoom;
      if (played > 0) return Blocked.alreadyPlayed;
      if (fledLastRoom) return Blocked.fledLastRoom;
      return null;
    }
    final card = move.target!;
    if (!slots.contains(card)) return Blocked.missingCard;
    if (move.cost > movesLeft) return Blocked.needTwoMoves;
    if (move.isFight && card.kind != Encounter.monster)
      return Blocked.wrongType;
    switch (move.kind) {
      case MoveKind.equip:
        if (card.kind != Encounter.weapon) return Blocked.wrongType;
      case MoveKind.heal:
        if (card.kind != Encounter.health) return Blocked.wrongType;
      case MoveKind.attack:
        if (weapon == null) return Blocked.noWeapon;
        if (lastKill != null && card.power >= lastKill!.power) {
          return Blocked.tooStrong;
        }
      case MoveKind.equipAndAttack:
        if (move.newWeapon!.kind != Encounter.weapon) return Blocked.wrongType;
        if (!slots.contains(move.newWeapon)) return Blocked.missingCard;
      case MoveKind.barehanded || MoveKind.flee:
        break;
    }
    return null;
  }

  /// The board previews this exact signed change before a drop.
  int hpChange(Move move) => switch (move.kind) {
    MoveKind.heal => healUsed ? 0 : math.min(maxHp - hp, move.target!.power),
    MoveKind.barehanded => -move.target!.power,
    MoveKind.attack || MoveKind.equipAndAttack => math.min(
      0,
      (move.newWeapon ?? weapon)!.power - move.target!.power,
    ),
    MoveKind.equip || MoveKind.flee => 0,
  };

  /// An illegal move is a complete no-op, including for stale or repeated drops.
  DungeonRun play(Move move) {
    if (blocked(move) != null) return this;
    if (move.kind == MoveKind.flee) {
      return _deal(
        [...draw, ...cards],
        hp: hp,
        number: number,
        weapon: weapon,
        lastKill: lastKill,
        fled: true,
        flees: flees + 1,
      );
    }
    final target = move.target!;
    final remaining = [...slots];
    remaining[remaining.indexOf(target)] = null;
    if (move.newWeapon != null) {
      remaining[remaining.indexOf(move.newWeapon)] = null;
    }
    final nextWeapon = move.kind == MoveKind.equip
        ? target
        : move.newWeapon ?? weapon;
    final nextKill = switch (move.kind) {
      MoveKind.equip => null,
      MoveKind.attack || MoveKind.equipAndAttack => target,
      _ => lastKill,
    };
    final nextHp = hp + hpChange(move);
    if (nextHp > 0 && !isFinalRoom && move.cost == movesLeft) {
      final carry = remaining.whereType<DungeonCard>().single;
      return _deal(
        [carry, ...draw],
        hp: nextHp,
        number: number + 1,
        weapon: nextWeapon,
        lastKill: nextKill,
        flees: flees,
      );
    }
    final healing = move.kind == MoveKind.heal;
    final grantBonus =
        isFinalRoom &&
        move.cost == movesLeft &&
        healing &&
        !healUsed &&
        nextHp == maxHp;
    return DungeonRun._(
      hp: nextHp,
      number: number,
      slots: List.unmodifiable(remaining),
      draw: draw,
      weapon: nextWeapon,
      lastKill: nextKill,
      fledLastRoom: fledLastRoom,
      flees: flees,
      healUsed: healUsed || healing,
      lastCard: target,
      bonus: grantBonus ? target.power : 0,
    );
  }
}
