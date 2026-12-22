import 'dart:convert';

import 'package:mostly_fatal/game/dungeon/run.dart';

import 'deals.dart';
import 'metrics.dart';
import 'policies.dart';
import 'room.dart';

const maxGestures = 58; // 44 individual plays and at most 14 retreats.

Json snapshot(DungeonRun state) => {
  'room': state.number,
  'hp': state.hp,
  'cards': state.slots.map(slotOf).toList(),
  'weapon': slotOf(state.weapon),
  'lastKill': slotOf(state.lastKill),
  'healUsed': state.healUsed,
  'left': state.movesLeft,
  'deck': state.draw.length,
  'canFlee': state.blocked(const Move.flee()) == null,
};

DungeonRun _apply(DungeonRun state, Move move) {
  final blocked = state.blocked(move);
  require(blocked == null, 'Illegal ${describeMove(move)} ($blocked).');
  final after = state.play(move);
  require(
    after.hp == state.hp + state.hpChange(move) &&
        after.resolved == state.resolved + move.cost &&
        after.hp <= DungeonRun.maxHp &&
        after.number <= 15,
    'Unexpected transition after ${describeMove(move)}.',
  );
  return after;
}

/// Hindsight only. Force one legal gesture, then give control back to the
/// planner. The original draw order is shared but fleeing may change it.
List<List<int>> alternatives(DungeonRun before) {
  final results = <List<int>>[];
  for (final move in legalMoves(before)) {
    var state = _apply(before, move);
    final control = Stream32(0); // The planner never draws from this stream.
    for (var step = 1; !state.finished; step++) {
      require(step < maxGestures, 'Unfinished choice probe.');
      final next = choose(Style.planner, Room.visible(state), control);
      state = _apply(state, next);
    }
    results.add([
      encodeMove(before, move),
      state.outcome.index,
      state.cleared,
      state.hp,
      state.score!,
    ]);
  }
  return results;
}

Json simulate(
  List<int> order,
  int seed,
  Style style, {
  bool sample = false,
  int? probeTurn,
  List<Json>? trace,
  ({int turn, int code})? substitute,
}) {
  var state = start(order);
  final metrics = Metrics();
  final control = Stream32(seed ^ 0x85ebca6b);
  final moves = <int>[];
  final probes = <Json>[];
  try {
    while (!state.finished) {
      require(
        moves.length < maxGestures,
        'Run exceeded $maxGestures gestures.',
      );
      final opening = state.played == 0;
      final room = Room.visible(state, plan: style.plans || opening);
      final move = substitute != null && moves.length + 1 == substitute.turn
          ? room.moves.singleWhere(
              (m) => encodeMove(state, m) == substitute.code,
            )
          : choose(style, room, control);
      final code = encodeMove(state, move);
      final after = _apply(state, move);
      moves.add(code);
      metrics.record(state, room, move, after);
      trace?.add({
        ...snapshot(state),
        ...describeMove(move),
        'hpAfter': after.hp,
        'legal': room.moves.length,
        'code': code,
        if (opening && !state.isFinalRoom) 'exits': metrics.visits.last[1],
      });
      if (style == Style.planner &&
          ((sample && opening) || moves.length == probeTurn)) {
        probes.add({
          'turn': moves.length,
          'room': state.number,
          'chosen': code,
          if (code == 0)
            'stay': encodeMove(state, choose(Style.stand, room, control)),
          'choices': alternatives(state),
        });
      }
      state = after;
    }
    metrics.complete(state);
    for (final probe in probes) {
      final rows = probe['choices'] as List<List<int>>;
      final chosen = rows.singleWhere((r) => r.first == probe['chosen']);
      require(
        chosen[1] == state.outcome.index &&
            chosen[2] == state.cleared &&
            chosen[3] == state.hp &&
            chosen[4] == state.score,
        'Replaying the selected branch diverged.',
      );
    }
    return {
      'outcome': state.outcome.name,
      'moves': moves,
      'values': metrics.values,
      'visits': metrics.visits,
      if (probes.isNotEmpty) 'probes': probes,
    };
  } catch (error) {
    throw StateError(
      jsonEncode({
        'seed': seed,
        'style': style.name,
        'order': order,
        'prefix': moves,
        'state': snapshot(state),
        'error': error.toString(),
      }),
    );
  }
}

Json deal(int seed, List<Style> styles, bool sample) {
  final order = shuffled(seed);
  return {
    'seed': seed,
    'order': order,
    'games': {
      for (final style in styles)
        style.name: simulate(order, seed, style, sample: sample),
    },
  };
}

/// Record a branch only after checking it against the original trajectory
/// and the independently continued probe. It never enters the trial counts.
Json branch(Json row, Json probe, int code) {
  final int turn = probe['turn'];
  final List expected = probe['choices'].singleWhere(
    (c) => c[0] == code,
    orElse: () => throw ArgumentError('No such action on this turn.'),
  );
  final trace = <Json>[];
  final int seed = row['seed'];
  final played = simulate(
    shuffled(seed),
    seed,
    Style.planner,
    trace: trace,
    substitute: (turn: turn, code: code),
  );
  final List original = row['games']['planner']['moves'];
  final List moves = played['moves'];
  final List values = played['values'];
  require(
    turn >= 1 &&
        turn <= moves.length &&
        moves[turn - 1] == code &&
        jsonEncode(original.sublist(0, turn - 1)) ==
            jsonEncode(moves.sublist(0, turn - 1)) &&
        expected[1] == Outcome.values.byName(played['outcome']).index &&
        expected[2] == values[Stat.cleared.index] &&
        expected[3] == values[Stat.hp.index] &&
        expected[4] == values[Stat.score.index],
    'Alternate replay diverged.',
  );
  return {
    'seed': seed,
    'style': 'planner',
    'substitution': turn,
    'steps': trace,
    'outcome': played['outcome'],
    'score': values[Stat.score.index],
    'cleared': values[Stat.cleared.index],
  };
}

Json replay(Json row, Style style, {int? turn}) {
  final seed = row['seed'] as int;
  final order = shuffled(seed);
  require(
    jsonEncode(order) == jsonEncode(row['order']),
    'Shuffle mismatch on $seed.',
  );
  final Json game = row['games'][style.name];
  final trace = <Json>[];
  final played = simulate(
    order,
    seed,
    style,
    sample: game.containsKey('probes'),
    trace: trace,
    probeTurn: turn,
  );
  if (turn != null) {
    require(
      style == Style.planner && turn >= 1 && turn <= trace.length,
      'Supply an existing planner turn, numbered from 1.',
    );
    final List<dynamic> probes = played['probes'];
    final probe = probes.firstWhere((p) => p['turn'] == turn);
    if (!game.containsKey('probes')) {
      played.remove('probes');
    } else if (!game['probes'].any((p) => p['turn'] == turn)) {
      probes.remove(probe);
    }
    require(
      jsonEncode(game) == jsonEncode(played),
      'Probe replay mismatch on $seed.',
    );
    return {'seed': seed, 'before': trace[turn - 1], ...probe};
  }
  require(
    jsonEncode(game) == jsonEncode(played),
    'Replay mismatch on $seed / ${style.name}.',
  );
  return {
    'seed': seed,
    'style': style.name,
    'order': order.map((i) => slots[i]).toList(),
    'steps': trace,
    'outcome': game['outcome'],
    'score': game['values'][Stat.score.index],
    'cleared': game['values'][Stat.cleared.index],
  };
}
