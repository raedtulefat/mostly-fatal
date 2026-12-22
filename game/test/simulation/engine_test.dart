@TestOn('vm')
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mostly_fatal/game/dungeon/run.dart';

import '../../tool/simulation/deals.dart';
import '../../tool/simulation/engine.dart';
import '../../tool/simulation/metrics.dart';
import '../../tool/simulation/policies.dart';
import '../../tool/simulation/room.dart';
import '../../tool/simulation/statistics.dart';
import '../dungeon/fixtures.dart';

void main() {
  group('Classic shuffles and controllers', () {
    test(
      'physical copies have permanent slots and totals cannot mask drift',
      () {
        final spec = mechanics();
        validateDeck(spec, classic: true);
        expect(spec.length, 44);
        expect(slotOf(card('Mummy')), 'M06a');
        expect(slotOf(card('Imp')), 'M06b');
        spec[0]['name'] = 'A new name';
        validateDeck(spec, classic: true);
        spec[0]['power'] = 3;
        spec[4]['power'] = 3;
        expect(spec.take(26).fold(0, (n, c) => n + (c['power'] as int)), 208);
        expect(() => validateDeck(spec, classic: true), throwsStateError);
        validateDeck(spec, classic: false);
        expect(
          () => validateDeck(spec..removeLast(), classic: false),
          throwsStateError,
        );
      },
    );

    test(
      'shuffle is stable across native runs, worker counts and control streams',
      () {
        expect(shuffled(1).take(12), [
          33,
          27,
          16,
          8,
          41,
          42,
          21,
          17,
          38,
          19,
          7,
          30,
        ]);
        expect(shuffled(maxSeed).take(6), [22, 34, 42, 33, 4, 16]);
        final a = deal(2, Style.values, false);
        final b = deal(2, Style.values.reversed.toList(), false);
        expect(a, b);
        expect(
          (a['order'] as List).toSet(),
          List.generate(44, (i) => i).toSet(),
        );
        expect(a['games']['planner']['moves'].take(8), [
          20,
          6,
          0,
          6,
          17,
          1,
          8,
          7,
        ]);
      },
    );

    test(
      'hidden draws cannot change a visible room, its plans or the decision',
      () {
        final a = firstRoom();
        final b = [...a.take(4), ...a.skip(4).toList().reversed];
        final states = [DungeonRun.start(a), DungeonRun.start(b)];
        expect(states.first.draw, isNot(states.last.draw));
        final rooms = states.map((s) => Room.visible(s)).toList();
        String plans(Room r) => jsonEncode([
          for (final p in r.paths)
            [
              p.steps.map(describeMove).toList(),
              p.hp,
              slotOf(p.weapon),
              slotOf(p.lastKill),
              slotOf(p.carry),
            ],
        ]);
        expect(plans(rooms.first), plans(rooms.last));
        for (final style in Style.values) {
          final picks = [
            for (final r in rooms) describeMove(choose(style, r, Stream32(27))),
          ];
          expect(picks.first, picks.last, reason: style.name);
        }
      },
    );

    test('all board drops are legal, unique and include correctly costed shortcuts', () {
      final start = DungeonRun.start(firstRoom());
      final menu = legalMoves(start);
      expect(
        menu.map((m) => encodeMove(start, m)),
        unorderedEquals([1, 2, 3, 4, 13, 15, 0]),
      );
      final hit = start.play(Move.combo(card('Longsword'), card('Ogre')));
      expect(hit.movesLeft, 1);
      expect(
        legalMoves(hit).map((m) => encodeMove(hit, m)),
        unorderedEquals([3, 4, 7]),
      );
      final fled = start.play(const Move.flee());
      expect(fled.draw.reversed.take(4).toList().reversed, start.cards);
      expect(Room.visible(fled).canFlee, isFalse);
      final victory = winningDeal();
      var s = DungeonRun.start(victory);
      while (!s.isFinalRoom) {
        s = s.play(nextMove(s));
      }
      expect(s.number, 15);
      expect(s.cards.length, 2);
      expect(Room.visible(s).canFlee, isFalse);
      final ending = s.play(nextMove(s));
      final last = choose(Style.planner, Room.visible(ending), Stream32(1));
      expect(ending.play(last).outcome, Outcome.bonusVictory);
    });

    test(
      'endings include ordinary wins, bonus wins and a lethal last card',
      () {
        for (final (seed, outcome, score) in [
          (2, 'victory', 3),
          (463, 'bonusVictory', null),
          (51, 'defeat', -5),
        ]) {
          final game = simulate(shuffled(seed), seed, Style.planner);
          expect(game['outcome'], outcome);
          if (score != null) expect(game['values'][Stat.score.index], score);
          expect(game['values'][Stat.cards.index], 44);
        }
      },
    );

    test(
      'a probe replays the chosen gesture and tries every other legal opening',
      () {
        final row = deal(51, [Style.planner], false);
        final saved = jsonEncode(row);
        final p = replay(row, Style.planner, turn: 10);
        expect(p['room'], 4);
        expect(p['chosen'], 16);
        expect(p['choices'], hasLength(9));
        expect(
          p['choices'],
          contains(equals([0, Outcome.victory.index, 15, 4, 4])),
        );
        expect(
          p['choices'],
          contains(equals([16, Outcome.defeat.index, 14, -5, -5])),
        );
        final alternate = branch(row, p, 0);
        expect(alternate['outcome'], 'victory');
        expect(alternate['score'], 4);
        expect(alternate['steps'][9]['move'], 'flee');
        expect(() => branch(row, p, 99), throwsArgumentError);
        expect(jsonEncode(row), saved);
        expect(() => replay(row, Style.planner, turn: 0), throwsStateError);
        row['games']['planner']['moves'][0] = 99;
        expect(() => replay(row, Style.planner), throwsStateError);
      },
    );
  });

  group('Indicators of repetition and choice', () {
    test('discard duplicate and dominated results, retain tradeoffs and other carries', () {
      final w = card('Longsword'), ogre = card('Ogre'), apple = card('Apple');
      final ok = Path([], 15, w, ogre, 0, card('Imp'));
      final copy = Path([], 15, w, ogre, 0, card('Mummy'));
      final weaker = Path([], 14, w, card('Skeleton'), 0, card('Imp'));
      final trade = Path([], 13, w, null, 0, card('Imp'));
      final other = Path([], 1, null, null, 0, apple);
      final fatal = Path([], 0, null, null, 0, null);
      expect(viableExits([weaker, ok, copy, other, trade, fatal]), [
        ok,
        other,
        trade,
      ]);
      expect(viableExits([fatal]), isEmpty);
    });

    test('all-monster lethal room has no surviving exit and may still allow escape', () {
      final run = DungeonRun.start(
        withOpening(['Ancient Dragon', 'Hydra', 'Chimera', 'Demon Lord']),
      );
      final room = Room.visible(run);
      expect(viableExits(room.paths), isEmpty);
      expect(choose(Style.planner, room, Stream32(1)).kind, MoveKind.flee);
      final metrics = Metrics()
        ..record(run, room, const Move.flee(), run.play(const Move.flee()));
      expect(metrics[Stat.noExit], 1);
      expect(metrics[Stat.trapped], 0);
    });

    test(
      'direct and two-step attacks give the same room pattern and accounting',
      () {
        final w = card('Longsword'), ogre = card('Ogre'), apple = card('Apple');
        Metrics record(List<Move> moves) {
          var s = DungeonRun.start(firstRoom());
          final m = Metrics();
          for (final action in [...moves, Move.heal(apple)]) {
            final next = s.play(action);
            m.record(s, Room.visible(s), action, next);
            s = next;
          }
          return m;
        }

        final combo = record([Move.combo(w, ogre)]);
        final separate = record([Move.equip(w), Move.attack(ogre)]);
        expect(combo.visits, separate.visits);
        expect(combo.visits.single.last, 'EAH');
        expect(combo[Stat.combos], 1);
        expect(separate[Stat.combos], 0);
        expect(combo[Stat.prevented], 6);
        expect(combo[Stat.damage], 2);
        expect(combo[Stat.healed], 2);
      },
    );

    test(
      'probes, flees and actions use different opportunity denominators',
      () {
        final summary = Summary([Style.planner]);
        for (final seed in [7, 51, 237]) {
          summary.add(deal(seed, [Style.planner], true));
        }
        final data = summary.finish(),
            s = data['styles']['planner'],
            t = s['totals'];
        expect(data['deals'], 3);
        expect(
          data['probes']['visits'],
          t['fullVisits'] + s['rooms'][14]['reached'],
        );
        expect(t['fullVisits'], t['canFlee'] + t['fled']);
        expect(
          t['singleExit'] + t['multipleExits'] + t['noExit'],
          t['fullVisits'],
        );
        expect(s['threeRepeats'], greaterThan(0));
        expect(s['acrossPairs'], greaterThan(t['comparable']));
        expect(data['probes']['rescuedDeals'], greaterThan(0));
      },
    );
  });
}
