@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/simulate.dart' as cli;
import '../../tool/simulation/archive.dart';
import '../../tool/simulation/comparison.dart';
import '../../tool/simulation/deals.dart';
import '../../tool/simulation/policies.dart';
import '../../tool/simulation/report.dart';
import '../../tool/simulation/statistics.dart';

void main() {
  group('Balance comparison', () {
    test('all five examples use raw win counts, not rounded percentages', () {
      for (final (wins, index, change) in [
        (2400, 120, 4),
        (2200, 110, 2),
        (2000, 100, 0),
        (1800, 90, -2),
        (1600, 80, -4),
      ]) {
        final result = paired(
          n: 10000,
          referenceWins: 2000,
          gained: wins - 1500,
          lost: 500,
        );
        expect(result['balancePercent'], index);
        expect(result['changePoints'], change);
        expect(result['candidateWins'], wins);
        if (change == 0) expect(result['direction'], 'inconclusive');
      }
    });

    test(
      'zero reference wins withholds the score, zero candidate wins gives zero',
      () {
        expect(
          paired(n: 3, referenceWins: 0, gained: 1, lost: 0)['balancePercent'],
          isNull,
        );
        expect(
          paired(n: 3, referenceWins: 1, gained: 0, lost: 1)['balancePercent'],
          0,
        );
        expect(
          () => paired(n: 0, referenceWins: 0, gained: 0, lost: 0),
          throwsStateError,
        );
        expect(
          () => paired(
            n: 3,
            referenceWins: 1,
            gained: 1,
            lost: 1,
            identical: true,
          ),
          throwsStateError,
        );
      },
    );

    test('paired resampling is stable and an interval touching zero is inconclusive', () {
      Json difference() =>
          paired(n: 100, referenceWins: 10, gained: 1, lost: 0);
      expect(difference(), difference());
      expect(difference()['interval95Points'].first, 0);
      expect(difference()['direction'], 'inconclusive');
      expect(
        paired(n: 100, referenceWins: 20, gained: 0, lost: 15)['direction'],
        'harder',
      );
      expect(wilson(0, 10000).last, greaterThan(0));
    });

    test(
      'seed and protocol mismatches are errors even at matching sample sizes',
      () {
        final a = manifest([1, 2], [Style.planner], 0);
        for (final list in [
          <int>[],
          [1, 1],
          [0],
          [maxSeed + 1],
        ]) {
          expect(() => validateSeeds(list), throwsStateError);
        }
        for (final other in [
          {
            'seeds': [2, 1],
          },
          {
            'seeds': [1],
          },
          {
            'styles': ['first'],
          },
          {'protocol': 'other'},
          {'tool': {}},
          {'shuffle': 'other'},
        ]) {
          expect(() => differences(a, {...a, ...other}), throwsStateError);
        }
        expect(() => manifest([1], [Style.first], 1), throwsStateError);
        expect(
          () => manifest([1], [Style.planner], 0, variant: 'unknown'),
          throwsStateError,
        );
        expect(sampleSeeds(List.generate(10000, (i) => i + 1), 500).take(3), [
          11,
          31,
          51,
        ]);
      },
    );

    test('a declared power change is visible even if no winner flips', () {
      final a = manifest([1, 2], [Style.planner], 0);
      final Json b = jsonDecode(jsonEncode(a));
      b['slots'][0]['name'] = 'Cosmetic rename';
      expect(differences(a, b), isEmpty);
      b['slots'][0]['power'] = 3;
      expect(() => differences(a, b), throwsStateError);
      b.addAll({'variant': 'fixture', 'change': 'Single power test'});
      expect(differences(a, b), {
        'M02a': {'from': 2, 'to': 3},
      });
    });
  });

  group('Local simulation evidence', () {
    test(
      'the saved Classic table uses plain arrows only for variable metrics',
      () {
        const dir = '../docs/simulation/baseline';
        final summary = readJson('$dir/summary.json');
        final rows = indicators(summary);
        expect(rows.map((r) => r[1]), [
          '',
          '',
          '↑',
          '↑',
          '↓',
          '↓',
          '↑',
          '↓',
          '↓',
          '↑',
        ]);
        expect(rows.map((r) => r[2]), [
          '70,000',
          '10,000',
          '10.10%',
          '10.08 of 15',
          '70.27%',
          '12.36%',
          '31.37%',
          '81.89%',
          '67.80%',
          '50.45%',
        ]);
        final table = indicatorTable(summary);
        expect(table, startsWith('| Metric | Better | Result |'));
        expect(
          indicatorNotes,
          startsWith('↑ Higher is better. ↓ Lower is better.'),
        );
        expect(indicatorNotes, isNot(contains('\uFE0F')));
        for (final doc in [
          '$dir/result.md',
          '$dir/report.md',
          '$dir/../findings.md',
        ]) {
          expect(File(doc).readAsStringSync(), contains(table));
        }
        expect(
          File('$dir/report.html').readAsStringSync(),
          contains(jsonEncode(rows)),
        );
        summary['probes']['lostDeals'] = 0;
        expect(indicators(summary).last.last, '—');
        summary['styles'].remove('planner');
        final partial = indicators(summary);
        expect(partial, hasLength(10));
        expect(partial.take(2), rows.take(2));
        expect(partial[2].last, '1.79%');
        expect(partial.skip(3).map((r) => r.last), everyElement('—'));
      },
    );

    test('frozen Classic trials, report and independent audit agree', () async {
      const dir = '../docs/simulation/baseline';
      final config = checkedReport(dir);
      expect(config['variant'], classic);
      expect(config['seeds'], List.generate(10000, (i) => i + 1));
      expect(config['probeSeeds'], hasLength(500));
      validateDeck(config['slots'], classic: true);
      final summary = Summary(stylesOf(config));
      var nextSeed = 1;
      await for (final line in rows(dir)) {
        final Json row = jsonDecode(line);
        expect(row['seed'], nextSeed);
        expect(row['order'], shuffled(nextSeed++));
        summary.add(row);
      }
      final actual = summary.finish();
      expect(actual, readJson('$dir/summary.json'));
      final Json planner = actual['styles']['planner'];
      expect(planner['outcomes'], {
        'victory': 1004,
        'bonusVictory': 6,
        'defeat': 8990,
      });
      expect(planner['rooms'].last['reached'], 3137);
      expect(planner['rooms'].last['trapped'], 2127);
      expect(actual['probes']['rescuedDeals'], 226);
      final audit = readJson('$dir/audit.json');
      expect(audit['runs'], actual['runs']);
      expect(audit['sampledVisits'], actual['probes']['visits']);
      expect(audit['legalChoices'], actual['probes']['choices']);
      var gestures = 0;
      for (final style in config['styles']) {
        final Json totals = actual['styles'][style];
        gestures += totals['totals']['gestures'] as int;
        for (final o in totals['outcomes'].keys) {
          expect(audit['outcomes'][style][o] ?? 0, totals['outcomes'][o]);
        }
      }
      expect(gestures, audit['gestures']);
      expect(await compare(dir, dir), readJson('$dir/comparison.json'));
    });

    test(
      'a mechanic report keeps the Classic rows with its own results',
      () async {
        final tmp = Directory.systemTemp.createTempSync('mechanic-report-');
        addTearDown(() => tmp.deleteSync(recursive: true));
        final dir = '${tmp.path}/sample';
        await cli.run(
          cli.Arguments([
            '--out=$dir',
            '--variant=fixture',
            '--change=Test the report with a smaller sample',
            '--seeds=1,2,51',
            '--styles=planner,stand',
            '--probe-seeds=0',
            '--jobs=1',
          ]),
        );
        expect(checkedReport(dir)['variant'], 'fixture');
        final result = File('$dir/result.md').readAsStringSync();
        expect(result, contains('Test the report with a smaller sample'));
        expect(result, contains('| Games simulated |  | 6 |'));
        expect(result, contains('| Unique shuffles |  | 3 |'));
        expect(
          result,
          contains('| Losses reversible by changing one move | ↑ | — |'),
        );
        expect(result, contains(indicatorTable(readJson('$dir/summary.json'))));
        Iterable<String> structure(String report) => const LineSplitter()
            .convert(report)
            .where((line) => line.startsWith('|'))
            .map((line) => line.split('|').take(3).join('|'));
        final reference = File('../docs/simulation/baseline/result.md')
            .readAsStringSync();
        expect(structure(result), structure(reference));
      },
    );

    test(
      'run, verify, compare, refuse overwrite and reject damaged archives',
      () async {
        final tmp = Directory.systemTemp.createTempSync(
          'classic-simulation-test-',
        );
        addTearDown(() => tmp.deleteSync(recursive: true));
        final dir = '${tmp.path}/sample';
        final options = cli.Arguments([
          '--out=$dir',
          '--seeds=1,2,51',
          '--jobs=1',
        ]);
        await cli.run(options);
        final config = checked(dir);
        expect(config['styles'], hasLength(Style.values.length));
        expect((await verify(dir, config, 2))['runsReplayed'], 21);
        final comparison = await compare(dir, dir);
        expect(comparison['balancePercent'], 100);
        expect(comparison['divergentGames'], 0);
        expect(comparison['lossToWin'], 0);
        expect(comparison['winToLoss'], 0);
        expect(comparison['direction'], 'identical');
        expect(comparison['behavior']['sameActions']['changePoints'], 0);
        final html = File('$dir/report.html').readAsStringSync();
        expect(html, isNot(contains('/*DATA*/')));
        expect(html, contains('Gameplay review'));
        await expectLater(cli.run(options), throwsStateError);
        final report = File('$dir/result.md');
        final saved = report.readAsStringSync();
        report.deleteSync();
        expect(() => checkedReport(dir), throwsStateError);
        await expectLater(compare(dir, dir), throwsStateError);
        report.writeAsStringSync(saved.replaceFirst('| 21 |', '| 22 |'));
        expect(() => checkedReport(dir), throwsStateError);
        await expectLater(compare(dir, dir), throwsStateError);
        report.writeAsStringSync(saved);
        final flag = File('$dir/INCOMPLETE')..writeAsStringSync('test');
        await expectLater(compare(dir, dir), throwsStateError);
        flag.deleteSync();
        final lines = await rows(dir).toList();
        File('$dir/$compressed')
            .writeAsBytesSync(gzip.encode(utf8.encode('${lines.first}\n')));
        await expectLater(compare(dir, dir), throwsStateError);
        await expectLater(verify(dir, config, 1), throwsStateError);
      },
    );

    test('a failed run is marked and cannot count as a defeat', () async {
      final tmp = Directory.systemTemp.createTempSync(
        'classic-simulation-test-',
      );
      addTearDown(() => tmp.deleteSync(recursive: true));
      final dir = '${tmp.path}/sample';
      await expectLater(
        cli.run(cli.Arguments(['--jobs=0', '--out=$dir'])),
        throwsStateError,
      );
      expect(File('$dir/INCOMPLETE').readAsStringSync(), contains('workers'));
      expect(File('$dir/result.md').existsSync(), isFalse);
      expect(() => checked(dir), throwsStateError);
    });
  });
}
