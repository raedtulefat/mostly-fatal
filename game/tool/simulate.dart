import 'dart:convert';
import 'dart:io';

import 'simulation/archive.dart';
import 'simulation/comparison.dart';
import 'simulation/deals.dart';
import 'simulation/engine.dart';
import 'simulation/policies.dart';
import 'simulation/report.dart';

const usage = '''Run from the game directory with the project Dart SDK.

dart tool/simulate.dart run [--size=quick|standard|full|N] [--start=1]
    [--seeds=1,17,42] [--styles=planner,stand,runner,health,hunter,first,random]
    [--probe-seeds=N] [--jobs=4] [--out=NEW_DIRECTORY]
    [--variant=NAME --change=DESCRIPTION]
dart tool/simulate.dart verify DIRECTORY [--jobs=4]
dart tool/simulate.dart replay DIRECTORY --seed=N [--style=planner] [--out=NEW_FILE]
dart tool/simulate.dart probe DIRECTORY --seed=N --turn=N [--move=CODE] [--out=NEW_FILE]
dart tool/simulate.dart compare REFERENCE CANDIDATE [--out=NEW_FILE]

Quick uses 100 deals, standard 1,000 and full 10,000. Explicit decimal
seeds replace size and start. Probes cover 5% of planner deals by default.
Every verified run produces a required ten-row result.md. Verify and compare
check it against the recorded results.''';

class Arguments {
  final List<String> positional = [];
  final Map<String, String> options = {};
  Arguments(List<String> args) {
    for (final arg in args) {
      if (!arg.startsWith('--')) {
        positional.add(arg);
        continue;
      }
      final split = arg.indexOf('=');
      require(split > 2 && split < arg.length - 1, 'Use --key=value.');
      final key = arg.substring(2, split);
      require(!options.containsKey(key), 'Duplicate --$key.');
      options[key] = arg.substring(split + 1);
    }
  }

  void check(int count, List<String> allowed) {
    require(positional.length == count, 'Wrong number of paths. See --help.');
    for (final key in options.keys) {
      require(allowed.contains(key), 'Unknown option --$key.');
    }
  }

  int number(String key, [int? fallback]) {
    final value = options[key];
    if (value == null && fallback != null) return fallback;
    require(value != null, 'Missing --$key.');
    return int.parse(value!, radix: 10);
  }

  List<int> seeds() {
    final list = options['seeds'];
    if (list != null) {
      require(
        !options.containsKey('start') && !options.containsKey('size'),
        'Specify --seeds or --size and --start.',
      );
      return list.split(',').map((s) => int.parse(s, radix: 10)).toList();
    }
    final n = switch (options['size'] ?? 'quick') {
      'quick' => 100,
      'standard' => 1000,
      'full' => maxDeals,
      _ => number('size'),
    };
    require(n > 0 && n <= maxDeals, 'Use 1–$maxDeals deals.');
    final first = number('start', 1);
    return List.generate(n, (i) => first + i);
  }

  void output(Json data) {
    final path = options['out'];
    final text = const JsonEncoder.withIndent('  ').convert(data);
    if (path == null) {
      stdout.writeln(text);
    } else {
      File(path)
        ..createSync(exclusive: true)
        ..writeAsStringSync('$text\n');
      stdout.writeln('Saved $path');
    }
  }
}

Future<void> run(Arguments args) async {
  args.check(0, [
    'size',
    'start',
    'seeds',
    'styles',
    'probe-seeds',
    'jobs',
    'out',
    'variant',
    'change',
  ]);
  final seeds = args.seeds();
  final options = args.options;
  final styles =
      options['styles']?.split(',').map(Style.values.byName).toList() ??
      Style.values;
  final samples = args.number(
    'probe-seeds',
    styles.contains(Style.planner)
        ? (seeds.length ~/ 20).clamp(1, seeds.length)
        : 0,
  );
  final config = manifest(
    seeds,
    styles,
    samples,
    variant: options['variant'] ?? classic,
    change: options['change'],
  );
  final jobs = args.number('jobs', 4);
  final dir =
      options['out'] ??
      'build/simulation/${DateTime.now().microsecondsSinceEpoch}';
  require(
    FileSystemEntity.typeSync(dir, followLinks: false) ==
        FileSystemEntityType.notFound,
    'Choose a new output directory. Existing results are preserved.',
  );
  Directory(dir).createSync(recursive: true);
  final marker = File('$dir/INCOMPLETE')..writeAsStringSync('In progress\n');
  try {
    writeJson('$dir/manifest.json', config);
    await generate(dir, config, jobs);
    final verified = await verify(dir, config, jobs);
    reports(dir, config);
    verifyResult(dir, config);
    writeJson('$dir/verification.json', verified);
    marker.deleteSync();
    stdout.writeln(
      'Verified ${verified['runsReplayed']} games. Saved $dir/result.md',
    );
  } catch (error, stack) {
    marker.writeAsStringSync('$error\n$stack');
    rethrow;
  }
}

Future<void> main(List<String> argv) async {
  try {
    if (argv.isEmpty || argv.first == '--help') {
      stdout.writeln(usage);
      return;
    }
    final args = Arguments(argv.skip(1).toList());
    final paths = args.positional;
    switch (argv.first) {
      case 'run':
        await run(args);
      case 'compare':
        args.check(2, ['out']);
        args.output(await compare(paths.first, paths.last));
      case 'verify':
        args.check(1, ['jobs']);
        final config = checkedReport(paths.single);
        final result = await verify(
          paths.single,
          config,
          args.number('jobs', 4),
        );
        stdout.writeln(
          'Verified ${result['runsReplayed']} games, all sampled choices and result.md.',
        );
      case 'probe':
      case 'replay':
        final probe = argv.first == 'probe';
        args.check(1, [
          'seed',
          if (probe) ...['turn', 'move'] else 'style',
          'out',
        ]);
        final seed = args.number('seed');
        final style = Style.values.byName(args.options['style'] ?? 'planner');
        final config = checked(paths.single);
        require(
          jsonEncode(config) == jsonEncode(liveInputs(config)),
          'Use the archived engine and controller versions to replay this deal.',
        );
        require(
          config['seeds'].contains(seed) &&
              config['styles'].contains(style.name),
          'Unknown seed or style in this archive.',
        );
        await for (final line in rows(paths.single)) {
          final Json row = jsonDecode(line);
          if (row['seed'] == seed) {
            final result = replay(
              row,
              style,
              turn: probe ? args.number('turn') : null,
            );
            args.output(
              args.options.containsKey('move')
                  ? branch(row, result, args.number('move'))
                  : result,
            );
            return;
          }
        }
        throw StateError('Missing deal $seed.');
      default:
        throw FormatException('Unknown command. See --help.');
    }
  } catch (error) {
    stderr.writeln('Simulation stopped. $error');
    exitCode = 1;
  }
}
