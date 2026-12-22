import 'dart:async';
import 'dart:convert';

import 'archive.dart';
import 'deals.dart';
import 'metrics.dart';
import 'report.dart' show checkedReport;
import 'statistics.dart';

bool _same(Object? a, Object? b) => jsonEncode(a) == jsonEncode(b);

Json differences(Json a, Json b) {
  require(
    a['variant'] == classic && _same(a['engine'], classicEngine),
    'The left side must be the Classic reference.',
  );
  for (final key in [
    'protocol',
    'shuffle',
    'simulator',
    'tool',
    'seeds',
    'headline',
    'metrics',
    'outcomes',
    'visits',
    'choices',
  ]) {
    require(_same(a[key], b[key]), 'Incompatible $key.');
  }
  require(
    a['protocol'] == protocol &&
        a['shuffle'] == shuffleVersion &&
        a['headline'] == 'planner' &&
        a['styles'].contains('planner') &&
        b['styles'].contains('planner'),
    'Missing or incompatible headline policy.',
  );
  validateSeeds((a['seeds'] as List).cast<int>());
  validateDeck(a['slots'], classic: true);
  validateDeck(b['slots'], classic: b['variant'] == classic);
  final changes = <String, dynamic>{};
  void check(String key, dynamic from, dynamic to) {
    if (!_same(from, to)) changes[key] = {'from': from, 'to': to};
  }

  for (var i = 0; i < slots.length; i++) {
    check(slots[i], a['slots'][i]['power'], b['slots'][i]['power']);
  }
  for (final key in ['maxHp', 'roomSize', 'engine']) {
    check(key, a[key], b[key]);
  }
  if (b['variant'] == classic) {
    require(changes.isEmpty, 'Classic changed without a candidate label.');
  } else {
    require(
      b['change'] is String && b['change'].trim().isNotEmpty,
      'Missing candidate description.',
    );
  }
  return changes;
}

class _Side {
  int wins = 0, n = 0;
  final sums = {for (final s in Stat.values) s.name: 0};
  Json accept(Json row, int seed, List<int> order) {
    require(
      row['seed'] == seed && _same(row['order'], order),
      'Unpaired shuffle on $seed.',
    );
    final Json game = row['games']['planner'];
    final List values = game['values'];
    require(values.length == Stat.values.length, 'Invalid metrics for $seed.');
    for (final stat in Stat.values) {
      sums[stat.name] = sums[stat.name]! + (values[stat.index] as int);
    }
    if (won(game)) wins++;
    n++;
    return game;
  }

  Json describe(Json input) => {
    'variant': input['variant'],
    'change': input['change'],
    'wins': wins,
    'losses': n - wins,
    'runs': n,
    'winPercent': 100 * wins / n,
    'means': {
      for (final key in [
        'cleared',
        'damage',
        'healed',
        'wasted',
        'prevented',
        'fled',
        'locked',
        'repeated',
      ])
        key: sums[key]! / n,
    },
  };
}

// Use the opportunity denominators on each side. A new design may change
// both how many rooms a player sees and how often a weapon is equipped.
Map<String, double?> _rates(Json summary) {
  final int n = summary['deals'];
  final Json style = summary['styles']['planner'], t = style['totals'];
  double? rate(int count, int base) => base == 0 ? null : 100 * count / base;
  final int streaks = (style['fleeStreak'] as List)
      .skip(3)
      .fold<int>(0, (sum, n) => sum + (n as int));
  return {
    'fledWhenAllowed': rate(t['fled'], t['canFlee']),
    'threeSuccessiveFlees': rate(streaks, n),
    'sameActions': rate(style['acrossRepeated'], style['acrossPairs']),
    'sameCarryThreeTimes': rate(style['threeCarries'], n),
    'multipleViableExits': rate(t['multipleExits'], t['fullVisits']),
    'weaponLocked': rate(t['locked'], t['armedVisits']),
    'unusedHealing': rate(t['wasted'], t['healed'] + t['wasted']),
    'reachedLastRoom': rate(style['rooms'].last['reached'], n),
    'diedInLastRoom': rate(
      style['rooms'].last['deaths'],
      style['rooms'].last['reached'],
    ),
  };
}

Json _change(double? from, double? to) => {
  'referencePercent': from,
  'candidatePercent': to,
  'changePoints': from == null || to == null ? null : to - from,
};

Future<Json> compare(String reference, String candidate) async {
  final a = checkedReport(reference), b = checkedReport(candidate);
  final changes = differences(a, b);
  final left = _Side(), right = _Side();
  final first = StreamIterator(rows(reference)),
      second = StreamIterator(rows(candidate));
  int gained = 0, lost = 0, divergent = 0;
  int? firstGain, firstLoss;
  try {
    for (final int seed in a['seeds']) {
      require(
        await first.moveNext() && await second.moveNext(),
        'Missing pair $seed.',
      );
      final order = shuffled(seed);
      final x = left.accept(jsonDecode(first.current), seed, order);
      final y = right.accept(jsonDecode(second.current), seed, order);
      if (!_same(x['moves'], y['moves']) ||
          !_same(x['values'], y['values']) ||
          !_same(x['visits'], y['visits']) ||
          x['outcome'] != y['outcome']) {
        require(changes.isNotEmpty, 'Identical inputs diverged on $seed.');
        divergent++;
      }
      if (!won(x) && won(y)) {
        gained++;
        firstGain ??= seed;
      } else if (won(x) && !won(y)) {
        lost++;
        firstLoss ??= seed;
      }
    }
    require(
      !await first.moveNext() && !await second.moveNext(),
      'Extra trials.',
    );
  } finally {
    await first.cancel();
    await second.cancel();
  }
  require(
    gained - lost == right.wins - left.wins,
    'Win flips do not reconcile.',
  );
  final referenceTotals = readJson('$reference/summary.json');
  final candidateTotals = readJson('$candidate/summary.json');
  final oldRates = _rates(referenceTotals), newRates = _rates(candidateTotals);
  return {
    'protocol': protocol,
    'shuffle': shuffleVersion,
    'policy': 'planner',
    'strategySource': a['tool']['policies'],
    'seeds': {
      'count': left.n,
      'first': a['seeds'].first,
      'last': a['seeds'].last,
      'manifest': digest('$reference/manifest.json'),
    },
    'reference': left.describe(a),
    'candidate': right.describe(b),
    'behavior': {
      for (final key in oldRates.keys)
        key: _change(oldRates[key], newRates[key]),
    },
    'winRateByStyle': {
      for (final key in a['styles'])
        if (b['styles'].contains(key))
          key: _change(
            referenceTotals['styles'][key]['winPercent'],
            candidateTotals['styles'][key]['winPercent'],
          ),
    },
    'differences': changes,
    'divergentGames': divergent,
    'firstLossToWin': firstGain,
    'firstWinToLoss': firstLoss,
    ...paired(
      n: left.n,
      referenceWins: left.wins,
      gained: gained,
      lost: lost,
      identical: changes.isEmpty,
    ),
  };
}
