import 'dart:math' as math;

import 'package:mostly_fatal/game/dungeon/run.dart';

import 'deals.dart';
import 'metrics.dart';
import 'policies.dart';

bool won(Json result) => switch (result['outcome']) {
  'victory' || 'bonusVictory' => true,
  'defeat' => false,
  _ => throw StateError('Missing or invalid outcome.'),
};

List<double> wilson(int successes, int n) {
  require(n > 0 && successes >= 0 && successes <= n, 'Invalid win counts.');
  const z = 1.96;
  final p = successes / n;
  final center = p + z * z / (2 * n);
  final margin = z * math.sqrt((p * (1 - p) + z * z / (4 * n)) / n);
  return [
    for (final x in [center - margin, center + margin])
      (100 * x / (1 + z * z / n)).clamp(0.0, 100.0),
  ];
}

/// Resample the n paired differences (+1, -1, 0), grouped by value.
/// The grouping is exact for the win-rate difference, including ties.
Json paired({
  required int n,
  required int referenceWins,
  required int gained,
  required int lost,
  bool identical = false,
}) {
  require(
    n > 0 &&
        n <= maxDeals &&
        referenceWins >= 0 &&
        referenceWins <= n &&
        gained >= 0 &&
        gained <= n - referenceWins &&
        lost >= 0 &&
        lost <= referenceWins,
    'Invalid paired counts.',
  );
  require(!identical || gained + lost == 0, 'Identical inputs diverged.');
  final wins = referenceWins + gained - lost;
  final points = 100 * (gained - lost) / n;
  const iterations = 2000;
  final rng = Stream32(0x43504c31);
  final samples = <int>[];
  if (gained + lost > 0) {
    for (int b = 0; b < iterations; b++) {
      var net = 0;
      for (int i = 0; i < n; i++) {
        final index = rng.pick(n);
        if (index < gained) {
          net++;
        } else if (index < gained + lost) {
          net--;
        }
      }
      samples.add(net);
    }
    samples.sort();
  }
  double quantile(int rank) =>
      samples.isEmpty ? 0 : 100 * samples[rank - 1] / n;
  final lo = quantile(50), hi = quantile(1950);
  return {
    'pairs': n,
    'referenceWins': referenceWins,
    'candidateWins': wins,
    'referencePercent': 100 * referenceWins / n,
    'candidatePercent': 100 * wins / n,
    'lossToWin': gained,
    'winToLoss': lost,
    'ties': n - gained - lost,
    'changePoints': points,
    'interval95Points': [lo, hi],
    'balancePercent': referenceWins == 0 ? null : 100 * wins / referenceWins,
    'direction': identical
        ? 'identical'
        : lo > 0
        ? 'easier'
        : hi < 0
        ? 'harder'
        : 'inconclusive',
  };
}

void _increment(Json row, String key, [int n = 1]) {
  row[key] = (row[key] ?? 0) + n;
}

class StyleTotals {
  final totals = {for (final s in Stat.values) s.name: 0};
  final outcomes = {'victory': 0, 'bonusVictory': 0, 'defeat': 0};
  final byRoom = List.generate(
    15,
    (_) => <String, dynamic>{
      for (final key in [
        'reached',
        'entryHp',
        'deaths',
        'visits',
        'fled',
        'noExit',
        'singleExit',
        'multipleExits',
        'armed',
        'locked',
        'spent',
        'trapped',
      ])
        key: 0,
    },
  );
  final Json patterns = {}, opening = {};
  int streaks = 0, persistentCarry = 0, lowHealth = 0, lockedRuns = 0;
  final fleeStreak = List.filled(15, 0);
  int acrossPairs = 0, acrossRepeated = 0, singleForced = 0, noExitFled = 0;
  int get wins => outcomes['victory']! + outcomes['bonusVictory']!;

  void add(Json game, String composition) {
    final values = (game['values'] as List).cast<int>();
    final finished = won(game);
    final String outcome = game['outcome'];
    outcomes[outcome] = outcomes[outcome]! + 1;
    for (final s in Stat.values) {
      totals[s.name] = totals[s.name]! + values[s.index];
    }
    if (values[Stat.longestRepeat.index] >= 3) streaks++;
    if (values[Stat.longestCarry.index] >= 3) persistentCarry++;
    if (values[Stat.lowestHp.index] <= 5) lowHealth++;
    if (values[Stat.locked.index] > 0) lockedRuns++;
    fleeStreak[values[Stat.longestFlee.index]]++;
    final Json group = opening.putIfAbsent(
      composition,
      () => <String, dynamic>{'deals': 0, 'wins': 0},
    );
    _increment(group, 'deals');
    if (finished) _increment(group, 'wins');

    int room = 0;
    bool replacement = false;
    String? previous;
    final List visits = game['visits'];
    for (var i = 0; i < visits.length; i++) {
      final List visit = visits[i];
      final int hp = visit[0], exits = visit[1], lock = visit[2];
      final String pattern = visit[3];
      final row = byRoom[room];
      _increment(row, 'visits');
      if (!replacement) {
        _increment(row, 'reached');
        _increment(row, 'entryHp', hp);
      }
      if (lock > 0) _increment(row, 'armed');
      if (lock >= 2) _increment(row, 'locked');
      if (lock == 3) _increment(row, 'spent');
      if (exits == 0) {
        _increment(row, 'noExit');
        if (replacement) _increment(row, 'trapped');
        if (pattern == 'F') noExitFled++;
      }
      if (exits == 1) {
        _increment(row, 'singleExit');
        if (replacement) singleForced++;
      }
      if (exits > 1) _increment(row, 'multipleExits');
      if (exits == -2) _increment(row, 'trapped');
      replacement = pattern == 'F';
      if (replacement) {
        _increment(row, 'fled');
      } else if (i == visits.length - 1) {
        if (!finished) _increment(row, 'deaths');
      } else {
        _increment(patterns, pattern);
        if (previous != null) {
          acrossPairs++;
          if (previous == pattern) acrossRepeated++;
        }
        previous = pattern;
        room++;
      }
    }
    require(
      room == values[Stat.cleared.index] - (finished ? 1 : 0),
      'Room count mismatch.',
    );
  }

  Json summary(int n) => {
    'wins': wins,
    'winPercent': 100 * wins / n,
    'wilson95': wilson(wins, n),
    'outcomes': outcomes,
    'totals': totals,
    'means': {for (final entry in totals.entries) entry.key: entry.value / n},
    'threeRepeats': streaks,
    'threeCarries': persistentCarry,
    'lowHealth': lowHealth,
    'lockedRuns': lockedRuns,
    'fleeStreak': fleeStreak,
    'acrossPairs': acrossPairs,
    'acrossRepeated': acrossRepeated,
    'singleForced': singleForced,
    'noExitFled': noExitFled,
    'rooms': byRoom,
    'patterns': patterns,
    'opening': opening,
  };
}

class Summary {
  Summary(this.styles);
  final List<Style> styles;
  late final byStyle = {for (final style in styles) style.name: StyleTotals()};
  late final winsPerDeal = List.filled(styles.length + 1, 0);
  final Json probes = {
    for (final k in [
      'deals',
      'visits',
      'choices',
      'flipped',
      'rescuable',
      'vulnerable',
      'lostDeals',
      'rescuedDeals',
      'wonDeals',
      'vulnerableDeals',
      'fleeChanged',
      'fleeAvailable',
      'fled',
      'fleeHelped',
      'fleeHurt',
    ])
      k: 0,
  };
  int n = 0, gained = 0, lost = 0;

  void add(Json row) {
    final List order = row['order'];
    final opening = order.take(4).map((i) => slots[i][0]).toList()..sort();
    final Json games = row['games'];
    var wins = 0;
    for (final key in byStyle.keys) {
      final Json game = games[key];
      byStyle[key]!.add(game, opening.join());
      if (won(game)) wins++;
    }
    n++;
    winsPerDeal[wins]++;
    final Json? planner = games['planner'];
    if (planner == null) return;
    final victory = won(planner);
    if (games.containsKey('stand') && won(games['stand']) != victory) {
      if (victory) {
        gained++;
      } else {
        lost++;
      }
    }
    if (planner['probes'] == null) return;
    _increment(probes, 'deals');
    _increment(probes, victory ? 'wonDeals' : 'lostDeals');
    var changed = false;
    for (final p in planner['probes']) {
      _increment(probes, 'visits');
      final List choices = p['choices'];
      _increment(probes, 'choices', choices.length);
      bool isWin(dynamic choice) => choice[1] != Outcome.defeat.index;
      if (choices.any((c) => isWin(c) != victory)) {
        changed = true;
        _increment(probes, 'flipped');
        _increment(probes, victory ? 'vulnerable' : 'rescuable');
      }
      if (choices.any((c) => c[0] == 0)) {
        _increment(probes, 'fleeAvailable');
        if (p['chosen'] == 0) {
          _increment(probes, 'fled');
          // Compare the actual retreat to taking the planner's best line
          // through this room. Both then follow the ordinary planner.
          final stay = choices.singleWhere((c) => c[0] == p['stay']);
          if (isWin(stay) != victory) {
            _increment(probes, 'fleeChanged');
            _increment(probes, victory ? 'fleeHelped' : 'fleeHurt');
          }
        }
      }
    }
    if (changed)
      _increment(probes, victory ? 'vulnerableDeals' : 'rescuedDeals');
  }

  Json finish() {
    require(n > 0, 'No trials.');
    return {
      'deals': n,
      'runs': n * styles.length,
      'winsPerDeal': winsPerDeal,
      'styles': {for (final e in byStyle.entries) e.key: e.value.summary(n)},
      'probes': probes,
      if (byStyle.keys.toSet().containsAll(['planner', 'stand']))
        'plannerVsStand':
            paired(
                n: n,
                referenceWins: byStyle['stand']!.wins,
                gained: gained,
                lost: lost,
              )
              ..remove('balancePercent')
              ..remove('direction'),
    };
  }
}
