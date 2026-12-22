import 'package:mostly_fatal/game/dungeon/board_actions.dart';
import 'package:mostly_fatal/game/dungeon/deck.dart';
import 'package:mostly_fatal/game/dungeon/run.dart';

import 'deals.dart';

List<Move> legalMoves(DungeonRun state) => [
  for (final spot in Spot.values)
    for (final move in spot.choices(state))
      if (state.blocked(move) == null) move,
  if (state.blocked(const Move.flee()) == null) const Move.flee(),
];

/// Only information a player can see or derive before drawing a new card.
/// In particular no engine position, draw pile, future score or deal seed.
class Room {
  Room._(
    this.hp,
    this.number,
    this.cards,
    this.weapon,
    this.lastKill,
    this.healUsed,
    this.moves,
    this.paths,
  );

  final int hp;
  final int number;
  final List<DungeonCard> cards;
  final DungeonCard? weapon;
  final DungeonCard? lastKill;
  final bool healUsed;
  final List<Move> moves;
  final List<Path> paths;

  bool get canFlee => moves.last.kind == MoveKind.flee;

  factory Room.visible(DungeonRun state, {bool plan = true}) {
    require(!state.finished, 'Cannot choose after a terminal result.');
    final moves = legalMoves(state);
    require(moves.isNotEmpty, 'No legal action in a live game.');
    final paths = <Path>[];
    if (plan) _expand(state, moves, [], paths);
    return Room._(
      state.hp,
      state.number,
      state.cards.toList(),
      state.weapon,
      state.lastKill,
      state.healUsed,
      moves,
      paths,
    );
  }

  // Equip + attack and the two individual drops have the same result.
  // Enumerate only single steps, ending strictly before the next deal.
  static void _expand(
    DungeonRun state,
    List<Move> moves,
    List<Move> prefix,
    List<Path> paths,
  ) {
    for (final move in moves) {
      if (move.kind == MoveKind.flee || move.newWeapon != null) continue;
      final after = state.play(move);
      final steps = [...prefix, move];
      if (after.finished || after.number != state.number) {
        paths.add(
          Path(
            steps,
            after.hp,
            after.weapon,
            after.lastKill,
            after.bonus,
            after.finished
                ? null
                : state.cards.singleWhere((c) => c != move.target),
          ),
        );
      } else {
        _expand(after, legalMoves(after), steps, paths);
      }
    }
  }
}

/// A complete line of play through only the cards currently on the table.
class Path {
  const Path(
    this.steps,
    this.hp,
    this.weapon,
    this.lastKill,
    this.bonus,
    this.carry,
  );
  final List<Move> steps;
  final int hp;
  final DungeonCard? weapon;
  final DungeonCard? lastKill;
  final int bonus;
  final DungeonCard? carry;

  bool get survived => hp > 0;

  Move get opening {
    final first = steps.first;
    if (first.kind == MoveKind.equip &&
        steps.length > 1 &&
        steps[1].kind == MoveKind.attack) {
      return Move.combo(first.target!, steps[1].target!);
    }
    return first;
  }

  // A spent weapon and empty hands can prevent exactly the same damage.
  int get ceiling =>
      weapon == null || lastKill?.power == 2 ? 0 : (lastKill?.power ?? 15) - 1;
  int get block => ceiling == 0 ? 0 : weapon!.power;

  bool _covers(Path other) =>
      carry?.kind == other.carry?.kind &&
      carry?.power == other.carry?.power &&
      hp >= other.hp &&
      block >= other.block &&
      ceiling >= other.ceiling;
}

/// Keep the non-dominated surviving ways to leave a full room without
/// fleeing. Ignore order and cosmetic twins. Different carries never dominate
/// each other, even if one would be preferable given the unseen deck.
List<Path> viableExits(List<Path> paths) {
  final best = <Path>[];
  for (final option in paths) {
    if (!option.survived || best.any((p) => p._covers(option))) continue;
    best.removeWhere(option._covers);
    best.add(option);
  }
  return best;
}
