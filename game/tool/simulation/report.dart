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

// Both renderers use the same figures. Never silently substitute a different
// controller when a custom run excludes the room planner.
List<List<String>> indicators(Json summary) {
  final Json styles = summary['styles'];
  final Json? planner = styles[Style.planner.name];
  if (planner == null) return [];
  final int n = summary['deals'];
  final Json totals = planner['totals'],
      last = planner['rooms'].last,
      probes = summary['probes'];
  final best = styles.values
      .map<int>((s) => s['wins'])
      .reduce((a, b) => a > b ? a : b);
  return [
    ['Games simulated', '', _count(summary['runs'])],
    ['Unique shuffles', '', _count(n)],
    ['Best tested strategy win rate', '⬆️', _rate(best, n)],
    [
      'Average rooms cleared',
      '⬆️',
      '${_fixed(planner['means']['cleared'])} of ${planner['rooms'].length}',
    ],
    ['Fled when allowed', '⬇️', _rate(totals['fled'], totals['canFlee'])],
    [
      'Weapon unable to attack',
      '⬇️',
      _rate(totals['locked'], totals['armedVisits']),
    ],
    ['Reached the final room', '⬆️', _rate(last['reached'], n)],
    ['Repetitive fleeing', '⬇️', _rate(_repeatFlees(planner), n)],
    [
      'Impossible-to-survive final rooms',
      '⬇️',
      _rate(last['trapped'], last['reached']),
    ],
    [
      'Losses reversible by changing one move',
      '⬆️',
      _rate(probes['rescuedDeals'], probes['lostDeals']),
    ],
  ];
}

const indicatorNotes =
    '⬆️ Higher is better. ⬇️ Lower is better. Blank cells mark fixed sample sizes. '
    'Arrows show design preferences. The last seven rows use the room planner. '
    'Repetitive fleeing means fleeing in at least three successive room numbers. '
    'The last row uses sampled losses only. A dash means no eligible observations.';

String indicatorTable(Json summary) {
  final rows = indicators(summary);
  if (rows.isEmpty) return '';
  return [
    '| Metric | Better | Result |',
    '| --- | :---: | ---: |',
    for (final row in rows) '| ${row.join(' | ')} |',
  ].join('\n');
}

String markdown(Json input, Json summary) {
  final int n = summary['deals'];
  final table = indicatorTable(summary);
  final buffer = StringBuffer('''# Mostly Fatal · ${input['variant']}

$n distinct shuffles · ${summary['runs']} simulated games · ${input['protocol']}

All styles face the same deals. Both kinds of victory count as wins. These are simulated results. Only the room planner determines the balance index. Test enjoyment with people.
${table.isEmpty ? '' : '\n$table\n\n$indicatorNotes\n'}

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
}
