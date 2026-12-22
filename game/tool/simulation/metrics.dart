import 'dart:math' as math;

import 'package:mostly_fatal/game/dungeon/deck.dart';
import 'package:mostly_fatal/game/dungeon/run.dart';

import 'deals.dart';
import 'room.dart';

enum Stat {
  cleared,
  score,
  hp,
  cards,
  gestures,
  damage,
  prevented,
  healed,
  wasted,
  hearts,
  discards,
  fullHeals,
  equips,
  unused,
  combos,
  attacks,
  bare,
  bareByChoice,
  armedVisits,
  locked,
  spent,
  lockWithoutReplacement,
  fullVisits,
  noExit,
  singleExit,
  multipleExits,
  trapped,
  canFlee,
  fled,
  longestFlee,
  finalTrapped,
  comparable,
  repeated,
  longestRepeat,
  longestCarry,
  lowestHp,
  recovered,
  comeback,
}

/// Measure what actually happened separately from the controller. Store a
/// compact per-visit history so a flee and its replacement stay distinct.
class Metrics {
  final List<int> values = List.filled(Stat.values.length, 0);
  final List<List<Object>> visits = [];

  Metrics() {
    this[Stat.lowestHp] = DungeonRun.maxHp;
  }

  int operator [](Stat s) => values[s.index];
  void operator []=(Stat s, int v) => values[s.index] = v;

  String? _previous;
  int _repeat = 0;
  DungeonCard? _carry;
  int _carries = 0;
  int _hits = 0;
  int _lastFlee = -1, _fleeStreak = 0;

  void _open(DungeonRun state, Room room) {
    final monsters = room.cards.where((c) => c.kind == Encounter.monster);
    var lock = 0;
    if (state.weapon != null && monsters.isNotEmpty) {
      this[Stat.armedVisits]++;
      lock = 1;
      if (!room.moves.any((m) => m.kind == MoveKind.attack)) {
        this[Stat.locked]++;
        lock = 2;
        if (state.lastKill?.power == 2) {
          this[Stat.spent]++;
          lock = 3;
        }
        if (!room.cards.any((c) => c.kind == Encounter.weapon)) {
          this[Stat.lockWithoutReplacement]++;
        }
      }
    }
    var exits = -1;
    if (state.isFinalRoom) {
      if (!room.paths.any((p) => p.survived)) {
        this[Stat.finalTrapped] = 1;
        exits = -2;
      }
    } else {
      exits = viableExits(room.paths).length;
      this[Stat.fullVisits]++;
      if (room.canFlee) this[Stat.canFlee]++;
      if (exits == 0) {
        this[Stat.noExit]++;
        if (!room.canFlee) this[Stat.trapped]++;
      } else if (exits == 1) {
        this[Stat.singleExit]++;
      } else {
        this[Stat.multipleExits]++;
      }
    }
    visits.add([state.hp, exits, lock, '']);
  }

  void record(DungeonRun state, Room room, Move move, DungeonRun after) {
    if (state.played == 0) _open(state, room);
    this[Stat.gestures]++;
    final action = switch (move.kind) {
      MoveKind.equip => 'E',
      MoveKind.attack => 'A',
      MoveKind.equipAndAttack => 'EA',
      MoveKind.barehanded => 'B',
      MoveKind.heal => 'H',
      MoveKind.flee => 'F',
    };
    final pattern = '${visits.last.last}$action';
    visits.last[3] = pattern;
    if (move.kind == MoveKind.flee) {
      this[Stat.fled]++;
      _fleeStreak = _lastFlee == state.number - 1 ? _fleeStreak + 1 : 1;
      _lastFlee = state.number;
      this[Stat.longestFlee] = math.max(this[Stat.longestFlee], _fleeStreak);
      _previous = null;
      _carry = null;
      return;
    }
    if (move.kind == MoveKind.equip || move.newWeapon != null) {
      if (state.weapon != null && _hits == 0) this[Stat.unused]++;
      this[Stat.equips]++;
      _hits = 0;
    }
    if (move.newWeapon != null) this[Stat.combos]++;
    final delta = after.hp - state.hp;
    if (move.isFight) {
      this[Stat.damage] -= delta;
      this[Stat.prevented] += move.target!.power + delta;
      if (move.kind == MoveKind.barehanded) {
        this[Stat.bare]++;
        if (state.blocked(Move.attack(move.target!)) == null) {
          this[Stat.bareByChoice]++;
        }
      } else {
        this[Stat.attacks]++;
        _hits++;
      }
    }
    if (move.kind == MoveKind.heal) {
      this[Stat.hearts]++;
      if (state.healUsed) {
        this[Stat.discards]++;
      } else if (delta == 0) {
        this[Stat.fullHeals]++;
      }
      this[Stat.healed] += delta;
      this[Stat.wasted] += move.target!.power - delta;
    }
    if (after.hp > 0) {
      this[Stat.lowestHp] = math.min(this[Stat.lowestHp], after.hp);
      if (this[Stat.lowestHp] <= 5 && after.hp >= 10) this[Stat.recovered] = 1;
    }
    if (state.number == after.number) return;
    if (_previous != null) this[Stat.comparable]++;
    if (_previous == pattern) {
      this[Stat.repeated]++;
      _repeat++;
    } else {
      _repeat = 1;
    }
    _previous = pattern;
    this[Stat.longestRepeat] = math.max(this[Stat.longestRepeat], _repeat);
    final carry = after.cards.first;
    _carries = _carry == carry ? _carries + 1 : 1;
    _carry = carry;
    this[Stat.longestCarry] = math.max(this[Stat.longestCarry], _carries);
  }

  void complete(DungeonRun end) {
    require(end.finished && end.score != null, 'Unfinished run.');
    this[Stat.cleared] = end.cleared;
    this[Stat.score] = end.score!;
    this[Stat.hp] = end.hp;
    this[Stat.cards] = end.resolved;
    if (end.won && this[Stat.lowestHp] <= 5) this[Stat.comeback] = 1;
    final monsterPower = DungeonCard.deck
        .where((c) => c.kind == Encounter.monster)
        .fold<int>(0, (sum, c) => sum + c.power);
    require(
      end.flees == this[Stat.fled] &&
          this[Stat.gestures] - end.flees + this[Stat.combos] == end.resolved &&
          DungeonRun.maxHp + this[Stat.healed] - this[Stat.damage] == end.hp &&
          this[Stat.damage] + this[Stat.prevented] + end.monsterPenalty ==
              monsterPower,
      'Card, health or damage accounting mismatch.',
    );
    require(
      end.won ? end.resolved == slots.length && end.hp > 0 : end.hp <= 0,
      'Invalid terminal outcome.',
    );
  }
}
