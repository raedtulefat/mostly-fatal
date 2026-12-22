import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:mostly_fatal/game/dungeon/deck.dart';
import 'package:mostly_fatal/game/dungeon/run.dart';

import 'deals.dart';
import 'engine.dart';
import 'metrics.dart';
import 'policies.dart';
import 'statistics.dart';

const classic = 'classic-v1';
const classicEngine = {
  'run': '88ab7af6fafbf8b69c76dddbde4cc27aeb132fb2',
  'board_actions': 'a33ee9b0defc20c9c9e66a2df6512d3fbba22869',
};
const classicSource = 'de518b0c29e29d927075647ec81366493f9185df';
const compressed = 'deals.jsonl.gz';

String digest(String path) {
  final result = Process.runSync('git', [
    'hash-object',
    '--no-filters',
    '--',
    path,
  ]);
  require(
    result.exitCode == 0,
    'Unable to identify $path. Run from the game directory.',
  );
  return (result.stdout as String).trim();
}

void writeJson(String path, Object data) =>
    File(path).writeAsStringSync('${jsonEncode(data)}\n');
Json readJson(String path) => jsonDecode(File(path).readAsStringSync());

List<int> sampleSeeds(List<int> seeds, int count) {
  require(count >= 0 && count <= seeds.length, 'Invalid probe sample size.');
  return [
    for (int i = 0; i < count; i++)
      seeds[((2 * i + 1) * seeds.length) ~/ (2 * count)],
  ];
}

Json manifest(
  List<int> seeds,
  List<Style> styles,
  int samples, {
  String variant = classic,
  String? change,
}) {
  validateSeeds(seeds);
  require(
    styles.isNotEmpty && styles.toSet().length == styles.length,
    'Missing or repeated style.',
  );
  require(
    samples == 0 || styles.contains(Style.planner),
    'Probes require the planner.',
  );
  final engine = {
    for (final key in classicEngine.keys)
      key: digest('lib/game/dungeon/$key.dart'),
  };
  final isClassic = variant == classic;
  if (isClassic) {
    require(
      change == null && jsonEncode(engine) == jsonEncode(classicEngine),
      'Classic rules changed. Specify --variant and --change for the candidate.',
    );
  } else {
    require(
      variant.trim().isNotEmpty && change != null && change.trim().isNotEmpty,
      'Describe the candidate with --variant and --change.',
    );
  }
  final deck = mechanics();
  validateDeck(deck, classic: isClassic);
  return {
    'protocol': protocol,
    'shuffle': shuffleVersion,
    'simulator': '1.0',
    'variant': variant,
    'change': change,
    'referenceSource': classicSource,
    'referenceRulebook': '1.2',
    'engine': engine,
    'maxHp': DungeonRun.maxHp,
    'roomSize': DungeonRun.roomSize,
    'tool': {
      for (final key in [
        'deals',
        'policies',
        'room',
        'engine',
        'metrics',
        'statistics',
      ])
        key: digest('tool/simulation/$key.dart'),
    },
    'slots': deck,
    'seeds': seeds,
    'probeSeeds': sampleSeeds(seeds, samples),
    'styles': styles.map((s) => s.name).toList(),
    'headline': Style.planner.name,
    'metrics': Stat.values.map((s) => s.name).toList(),
    'outcomes': Outcome.values.map((o) => o.name).toList(),
    'visits': ['hp', 'viableExits', 'weaponStatus', 'actions'],
    'choices': ['gesture', 'outcomeIndex', 'roomsCleared', 'hp', 'score'],
  };
}

List<Style> stylesOf(Json input) => [
  for (final name in input['styles']) Style.values.byName(name),
];

Json liveInputs(Json input) => manifest(
  (input['seeds'] as List).cast<int>(),
  stylesOf(input),
  input['probeSeeds'].length,
  variant: input['variant'],
  change: input['change'],
);

Stream<String> rows(String dir) =>
    File('$dir/$compressed')
        .openRead()
        .transform(gzip.decoder)
        .transform(utf8.decoder)
        .transform(const LineSplitter());

List<Json> _chunk(List<int> seeds, List<Style> styles, Set<int> selected) => [
  for (final seed in seeds) deal(seed, styles, selected.contains(seed)),
];

// Keep the seed order independent of how many workers finish at once.
Stream<Json> _simulate(Json input, int jobs) async* {
  require(jobs > 0 && jobs <= 8, 'Choose between one and eight workers.');
  final seeds = (input['seeds'] as List).cast<int>();
  final selected = (input['probeSeeds'] as List).cast<int>().toSet();
  final styles = stylesOf(input);
  const size = 64;
  for (int i = 0; i < seeds.length; i += size * jobs) {
    final tasks = <Future<List<Json>>>[];
    for (int j = i; j < math.min(seeds.length, i + size * jobs); j += size) {
      final batch = seeds.sublist(j, math.min(j + size, seeds.length));
      tasks.add(Isolate.run(() => _chunk(batch, styles, selected)));
    }
    for (final batch in await Future.wait(tasks)) {
      for (final row in batch) {
        yield row;
      }
    }
  }
}

class _Examples {
  final Map<String, Json> examples = {};
  void add(Json row, Style style) {
    final Json game = row['games'][style.name];
    int value(Stat key) => game['values'][key.index];
    void save(String label, {Json? probe}) {
      examples.putIfAbsent(
        label,
        () => <String, dynamic>{
          'label': label,
          ...replay(row, style),
          if (probe != null) ...{
            'highlight': probe['turn'],
            'probe': probe,
            'alternate': branch(
              row,
              probe,
              probe['choices'].firstWhere(
                (c) => c[1] != Outcome.defeat.index,
              )[0],
            ),
          },
        },
      );
    }

    if (game['outcome'] == 'bonusVictory') save('Bonus victory');
    if (game['outcome'] == 'victory') save('Victory');
    if (value(Stat.comeback) > 0) save('Won after falling to 5 HP or less');
    if (!won(game) && value(Stat.cleared) == 14) save('Last room defeat');
    if (value(Stat.cleared) <= 2) save('Early defeat');
    if (value(Stat.longestRepeat) >= 3)
      save('Three identical rooms of actions');
    if (value(Stat.longestCarry) >= 3) save('Same card carried three times');
    if (value(Stat.longestFlee) >= 7) save('Fled in seven successive rooms');
    if (value(Stat.lockWithoutReplacement) >= 2)
      save('Weapon locked without a replacement');
    for (final probe in game['probes'] ?? []) {
      if (!won(game) &&
          probe['choices'].any((c) => c[1] != Outcome.defeat.index)) {
        save('A different move wins', probe: probe);
      }
    }
    if (examples.isEmpty) save('First deal');
  }

  Json finish() => {
    'names': {for (final c in DungeonCard.deck) slotOf(c)!: c.name},
    'records': examples.values.toList(),
  };
}

Future<void> generate(String dir, Json config, int jobs) async {
  final archive = File('$dir/$compressed').openWrite();
  final sink = utf8.encoder.fuse(gzip.encoder).startChunkedConversion(archive);
  final summary = Summary(stylesOf(config));
  final examples = _Examples();
  final primary = summary.styles.contains(Style.planner)
      ? Style.planner
      : summary.styles.first;
  final orders = <String>{};
  try {
    await for (final row in _simulate(config, jobs)) {
      require(
        orders.add(jsonEncode(row['order'])),
        'Repeated shuffle on ${row['seed']}.',
      );
      sink.add('${jsonEncode(row)}\n');
      summary.add(row);
      examples.add(row, primary);
      if (summary.n % 1000 == 0) stderr.writeln('Played ${summary.n} deals.');
    }
  } finally {
    sink.close();
    await archive.done;
  }
  writeJson('$dir/summary.json', summary.finish());
  writeJson('$dir/examples.json', examples.finish());
}

Json seal(String dir, Json config) => {
  'dealsReplayed': config['seeds'].length,
  'runsReplayed': config['seeds'].length * config['styles'].length,
  'sampledDealsReplayed': config['probeSeeds'].length,
  'artifacts': {
    for (final name in [
      'manifest.json',
      compressed,
      'summary.json',
      'examples.json',
    ])
      name: digest('$dir/$name'),
  },
};

Json checked(String dir) {
  require(!File('$dir/INCOMPLETE').existsSync(), 'Incomplete results in $dir.');
  final config = readJson('$dir/manifest.json');
  require(
    jsonEncode(seal(dir, config)) ==
        jsonEncode(readJson('$dir/verification.json')),
    'Unverified or changed archive in $dir.',
  );
  return config;
}

/// The second pass repeats every outcome, action, metric, probe and summary.
/// It also checks the compressed record count including any extra trailing row.
Future<Json> verify(String dir, Json config, int jobs) async {
  require(
    jsonEncode(liveInputs(config)) == jsonEncode(config),
    'Inputs differ. Replay with the archived engine and controller versions.',
  );
  final archive = StreamIterator(rows(dir));
  final summary = Summary(stylesOf(config));
  final examples = _Examples();
  final primary = summary.styles.contains(Style.planner)
      ? Style.planner
      : summary.styles.first;
  try {
    await for (final row in _simulate(config, jobs)) {
      require(
        await archive.moveNext() && archive.current == jsonEncode(row),
        'Replay diverged at seed ${row['seed']}.',
      );
      summary.add(row);
      examples.add(row, primary);
      if (summary.n % 1000 == 0) stderr.writeln('Verified ${summary.n} deals.');
    }
    require(!await archive.moveNext(), 'Unexpected extra deal.');
  } finally {
    await archive.cancel();
  }
  require(
    jsonEncode(summary.finish()) == jsonEncode(readJson('$dir/summary.json')),
    'Totals diverged.',
  );
  // A cosmetic rename cannot invalidate an existing replay.
  require(
    jsonEncode(examples.finish()['records']) ==
        jsonEncode(readJson('$dir/examples.json')['records']),
    'Selected replays diverged.',
  );
  return seal(dir, config);
}
