import 'dart:convert';
import 'dart:io';

import 'archive.dart';
import 'deals.dart';
import 'policies.dart';

String _fixed(num n) => n.toStringAsFixed(2);
String _rate(int n, int d) => d == 0 ? '—' : '${_fixed(100 * n / d)}%';
String _count(int n) => n.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+$)'),
  (m) => '${m[1]},',
);

int _repeatFlees(Json style) => (style['fleeStreak'] as List)
    .skip(3)
    .fold<int>(0, (n, x) => n + (x as int));

// Every test uses the same ten rows. A custom run can omit the planner,
// in which case its measurements are unavailable for that run.
List<List<String>> indicators(Json summary) {
  final Json styles = summary['styles'];
  final Json? planner = styles[Style.planner.name];
  final int n = summary['deals'];
  final Json probes = summary['probes'];
  String measured(String Function(Json) value) =>
      planner == null ? '—' : value(planner);
  final best = styles.values
      .map<int>((s) => s['wins'])
      .reduce((a, b) => a > b ? a : b);
  return [
    ['Games simulated', '', _count(summary['runs'])],
    ['Unique shuffles', '', _count(n)],
    ['Best tested strategy win rate', '↑', _rate(best, n)],
    [
      'Average rooms cleared',
      '↑',
      measured(
        (p) => '${_fixed(p['means']['cleared'])} of ${p['rooms'].length}',
      ),
    ],
    [
      'Fled when allowed',
      '↓',
      measured((p) => _rate(p['totals']['fled'], p['totals']['canFlee'])),
    ],
    [
      'Weapon unable to attack',
      '↓',
      measured((p) => _rate(p['totals']['locked'], p['totals']['armedVisits'])),
    ],
    [
      'Reached the final room',
      '↑',
      measured((p) => _rate(p['rooms'].last['reached'], n)),
    ],
    ['Repetitive fleeing', '↓', measured((p) => _rate(_repeatFlees(p), n))],
    [
      'Impossible-to-survive final rooms',
      '↓',
      measured(
        (p) => _rate(p['rooms'].last['trapped'], p['rooms'].last['reached']),
      ),
    ],
    [
      'Losses reversible by changing one move',
      '↑',
      measured((_) => _rate(probes['rescuedDeals'], probes['lostDeals'])),
    ],
  ];
}

const indicatorNotes =
    '↑ Higher is better. ↓ Lower is better. Blank cells mark fixed sample sizes. '
    'Arrows show design preferences. The last seven rows use the room planner. '
    'Repetitive fleeing means fleeing in at least three successive room numbers. '
    'The last row uses sampled losses only. A dash means no measurement was available.';

String indicatorTable(Json summary) {
  final rows = indicators(summary);
  return [
    '| Metric | Better | Result |',
    '| --- | :---: | ---: |',
    for (final row in rows) '| ${row.join(' | ')} |',
  ].join('\n');
}

// Keep the short report independent of commentary and the detailed review.
// Its inputs have already been checked against the archived games.
String resultMarkdown(Json input, Json summary) {
  String line(String text) =>
      const HtmlEscape(HtmlEscapeMode.element)
          .convert(text.trim().replaceAll(RegExp(r'\s+'), ' '));
  final isClassic = input['variant'] == classic;
  final title = isClassic ? 'Classic v1' : line(input['variant']);
  final change = isClassic
      ? 'Original deck and rules from v0.0.1124, before the new mechanic tests.'
      : line(input['change']);
  final Json probes = summary['probes'];
  return '''# $title · Gameplay result

$change

${indicatorTable(summary)}

$indicatorNotes

**Play styles** ${input['styles'].length} · **Deals tested for alternative moves** ${_count(probes['deals'])} · **Sampled losses** ${_count(probes['lostDeals'])}
''';
}

void verifyResult(String dir, Json input) {
  final result = File('$dir/result.md');
  require(result.existsSync(), 'Missing required result.md in $dir.');
  final expected = resultMarkdown(input, readJson('$dir/summary.json'));
  require(
    result.readAsStringSync().replaceAll('\r\n', '\n') == expected,
    'The result.md report in $dir does not match its verified run.',
  );
}

Json checkedReport(String dir) {
  final input = checked(dir);
  verifyResult(dir, input);
  return input;
}

String markdown(Json input, Json summary) {
  final int n = summary['deals'];
  final table = indicatorTable(summary);
  final buffer = StringBuffer('''# Mostly Fatal · ${input['variant']}

$n distinct shuffles · ${summary['runs']} simulated games · ${input['protocol']}

All styles face the same deals. Both kinds of victory count as wins. These are simulated results. Only the room planner determines the balance index. Test enjoyment with people.

$table

$indicatorNotes

| Style | Wins | Bonus included | Losses | Win rate | 95% Wilson interval | Rooms cleared | Damage | Blocked damage | Healing | Flees |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
''');
  for (final style in stylesOf(input)) {
    final Json s = summary['styles'][style.name],
        m = s['means'],
        o = s['outcomes'];
    final List ci = s['wilson95'];
    buffer.writeln(
      '| ${style.label} | ${s['wins']} | ${o['bonusVictory']} | ${o['defeat']} | ${_fixed(s['winPercent'])}% | ${_fixed(ci.first)}–${_fixed(ci.last)}% | ${_fixed(m['cleared'])} | ${_fixed(m['damage'])} | ${_fixed(m['prevented'])} | ${_fixed(m['healed'])} | ${_fixed(m['fled'])} |',
    );
  }
  buffer.writeln('''

Amounts from rooms cleared through flees are per game. Damage includes lethal overkill.

| Style | Fled when allowed | Fled in ≥3 successive rooms | Repeated sequence | No eligible target | Unused healing | Multiple exits |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |''');
  for (final style in stylesOf(input)) {
    final Json s = summary['styles'][style.name], t = s['totals'];
    final streak = _repeatFlees(s);
    buffer.writeln(
      '| ${style.label} | ${_rate(t['fled'], t['canFlee'])} | ${_rate(streak, n)} | ${_rate(s['acrossRepeated'], s['acrossPairs'])} | ${_rate(t['locked'], t['armedVisits'])} | ${_rate(t['wasted'], t['healed'] + t['wasted'])} | ${_rate(t['multipleExits'], t['fullVisits'])} |',
    );
  }
  buffer.writeln(
    '''

Repeated sequence compares adjacent cleared full rooms even across a retreat. Weapon eligibility requires an equipped weapon and at least one monster at entry. Unused healing counts lost HP capacity on played items. Multiple exits counts full room visits with two or more distinct, non-dominated surviving outcomes before fleeing.''',
  );
  final Json? planner = summary['styles'][Style.planner.name];
  if (planner != null) {
    buffer.writeln('''

## Room planner

| Room | Reached | Fled | Deaths | No way out on entry with fleeing unavailable | Deaths per arrival |
| --- | ---: | ---: | ---: | ---: | ---: |''');
    int i = 0;
    for (final r in planner['rooms']) {
      buffer.writeln(
        '| ${++i} | ${r['reached']} | ${r['fled']} | ${r['deaths']} | ${r['trapped']} | ${_rate(r['deaths'], r['reached'])} |',
      );
    }
    final Json p = summary['probes'];
    if (p['deals'] > 0) {
      buffer.writeln(
        '''

## Changing one opening move

Across ${p['deals']} sampled deals, the planner faced ${p['visits']} room visits and ${p['choices']} legal opening gestures. Changing one gesture and handing control back to the planner flipped the result in at least one branch on ${p['flipped']} visits. Of ${p['lostDeals']} losses, ${p['rescuedDeals']} had a winning alternative somewhere along the recorded route. This uses hindsight and does not establish the best possible move.''',
      );
    }
  }
  return buffer.toString();
}

void reports(String dir, Json input) {
  final summary = readJson('$dir/summary.json');
  final data = jsonEncode({
    'variant': input['variant'],
    'change': input['change'],
    'styles': {
      for (final s in stylesOf(input)) s.name: [s.label, s.description],
    },
    'slots': {for (final c in input['slots']) c['slot']: c},
    'summary': summary,
    'indicators': indicators(summary),
    'indicatorNotes': indicatorNotes,
    ...readJson('$dir/examples.json'),
  }).replaceAll('<', r'\u003c');
  final html = File('tool/simulation/report.html').readAsStringSync();
  require(html.contains('/*DATA*/'), 'Missing report placeholder.');
  File('$dir/report.html')
      .writeAsStringSync(html.replaceFirst('/*DATA*/', data));
  File('$dir/report.md').writeAsStringSync(markdown(input, summary));
  File('$dir/result.md').writeAsStringSync(resultMarkdown(input, summary));
}
