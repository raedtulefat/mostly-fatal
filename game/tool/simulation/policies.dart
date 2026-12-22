import 'dart:math' as math;

import 'package:mostly_fatal/game/dungeon/deck.dart';
import 'package:mostly_fatal/game/dungeon/run.dart';

import 'deals.dart';
import 'room.dart';

enum Style {
  planner(
    'Room planner',
    'Weigh health, future weapon use and the card carried. Flee a costly room.',
  ),
  stand('Stand ground', 'Use the room planner, but never flee.'),
  runner(
    'Always flee',
    'Use the room planner after fleeing every eligible room.',
  ),
  health(
    'Protect HP',
    'Maximize health at the exit. Flee if facing a loss of 6 HP or more.',
  ),
  hunter(
    'Hunt high',
    'Fight the strongest eligible monster, upgrade when stuck and heal when hurt.',
  ),
  first(
    'Left to right',
    'Take the first visible card, using the equipped weapon if possible.',
  ),
  random(
    'Random',
    'Choose uniformly from all legal gestures, including flee and fatal moves.',
  );

  const Style(this.label, this.description);
  final String label;
  final String description;

  bool get plans => switch (this) {
    first || hunter || random => false,
    _ => true,
  };
}

Move choose(Style style, Room room, Stream32 control) {
  switch (style) {
    case Style.random:
      return room.moves[control.pick(room.moves.length)];
    case Style.first:
      final card = room.cards.first;
      return room.moves.lastWhere(
        (m) => m.target == card && m.newWeapon == null,
      );
    case Style.hunter:
      return _hunt(room);
    case Style.runner:
    case Style.stand:
    case Style.health:
    case Style.planner:
      if (room.canFlee && style == Style.runner) return const Move.flee();
      final health = style == Style.health;
      final path = _highest(room.paths, (p) => _value(p, health, room.number));
      if (room.canFlee && style != Style.stand) {
        if (!path.survived) return const Move.flee();
        if (health) {
          if (room.hp - path.hp >= 6) return const Move.flee();
        } else {
          // Returning the four cards defers *all* of their value and cost.
          final before =
              room.hp * 10 +
              _reserve(room.weapon, room.lastKill, room.number) +
              room.cards.fold<int>(0, (sum, c) => sum + _carry(c));
          if (before >= _value(path, false, room.number))
            return const Move.flee();
        }
      }
      return path.opening;
  }
}

// Integer tenths of HP. These are controller preferences, never added to
// the game's actual score. The final room needs no reserve.
int _reserve(DungeonCard? weapon, DungeonCard? last, int number) {
  if (weapon == null) return 0;
  final ceiling = (last?.power ?? 15) - 1;
  if (ceiling < 2) return 0;
  final int value =
      math.min(weapon.power, ceiling) * math.min(20, 2 * ceiling - 2);
  // After room 14 only two cards can still benefit from this weapon.
  return number == 14 ? math.min(value, weapon.power * 6) : value;
}

int _value(Path p, bool health, int number) {
  if (!p.survived) return -10000 + p.steps.length * 100 + p.hp;
  if (p.carry == null) return (p.hp + p.bonus) * 10;
  final reserve = _reserve(p.weapon, p.lastKill, number);
  if (health) return p.hp * 1000 + reserve;
  return p.hp * 10 + reserve + _carry(p.carry!);
}

int _carry(DungeonCard card) => switch (card.kind) {
  Encounter.health => card.power * 8,
  Encounter.weapon => card.power * 12,
  Encounter.monster => -card.power * 6,
};

Move _hunt(Room room) {
  final moves = room.moves;
  final attacks = moves.where((m) => m.kind == MoveKind.attack);
  final weapons = moves.where((m) => m.kind == MoveKind.equip);
  final hearts = moves.where((m) => m.kind == MoveKind.heal);
  int power(Move m) => m.target!.power;
  if (hearts.isNotEmpty && !room.healUsed && room.hp <= 12) {
    return _highest(hearts, power);
  }
  if (attacks.isNotEmpty) return _highest(attacks, power);
  if (weapons.isNotEmpty) return _highest(weapons, power);
  if (room.canFlee) return const Move.flee();
  if (hearts.isNotEmpty) return _highest(hearts, power);
  return _highest(moves, (m) => -power(m));
}

// Ties retain the first path in board gesture order.
T _highest<T>(Iterable<T> choices, int Function(T) score) {
  final it = choices.iterator;
  if (!it.moveNext()) throw StateError('No choices.');
  var best = it.current;
  var bestScore = score(best);
  while (it.moveNext()) {
    final value = score(it.current);
    if (value > bestScore) {
      best = it.current;
      bestScore = value;
    }
  }
  return best;
}
