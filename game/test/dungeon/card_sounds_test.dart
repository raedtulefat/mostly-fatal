import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mostly_fatal/game/dungeon/board_actions.dart';
import 'package:mostly_fatal/game/dungeon/board_layout.dart';
import 'package:mostly_fatal/game/dungeon/card_motion.dart';
import 'package:mostly_fatal/game/dungeon/card_sounds.dart';
import 'package:mostly_fatal/game/dungeon/run.dart';

import 'fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final placement = Placement(42);
  BoardLayout layout(DungeonRun run) =>
      BoardLayout(const Size(390, 844), run, placement, EdgeInsets.zero);
  final first = DungeonRun.start(winningDeal());
  final opening = TableMotion.opening(layout(first));
  final flee = TableMotion.play(
    layout(first),
    layout(first.play(const Move.flee())),
    const Move.flee(),
  );

  test(
    'the four flicks match the audition and returns precede the new deal',
    () {
      final draw = CardSounds.cues(opening, reduced: false);
      expect(draw.keys, CardSounds.assets.take(4));
      expect(draw.values, [229, 377, 525, 673]);
      final back = CardSounds.cues(flee, reduced: false);
      expect(back.keys, [...CardSounds.assets.skip(4).take(4), ...draw.keys]);
      expect(back.values, [273, 366, 459, 552, 1018, 1166, 1314, 1462]);
    },
  );

  test('only new cards sound through the last draw of a complete run', () {
    var run = first;
    var count = 4;
    while (!run.finished) {
      final move = nextMove(run);
      final next = run.play(move);
      if (next.finished) break;
      final motion = TableMotion.play(
        layout(run),
        layout(next),
        move,
        source: Spot.values[run.slots.indexOf(move.target)],
      );
      final cues = CardSounds.cues(motion, reduced: false);
      final drawn = run.draw.length - next.draw.length;
      expect(cues.keys, CardSounds.assets.take(drawn));
      expect(cues.values, [539, 687, 835].take(drawn));
      count += cues.length;
      run = next;
    }
    expect(count, 44);
    expect(run.draw, isEmpty);
  });

  test('reduce motion gives a single short cue per action', () {
    expect(CardSounds.cues(opening, reduced: true), {
      CardSounds.assets.first: 0,
    });
    expect(CardSounds.cues(flee, reduced: true), {
      'assets/audio/red_clay_landing.wav': 0,
      CardSounds.assets[4]: 120,
      CardSounds.assets.first: 240,
    });
  });

  test('only the ten selected card and chip recordings are preloaded', () {
    expect(
      CardSounds.assets,
      unorderedEquals({
        ...CardSounds.cues(flee, reduced: false).keys,
        ...CardSounds.chipCues(520).keys,
      }),
    );
    expect(CardSounds.assets, hasLength(10));
  });

  if (!kIsWeb) {
    testWidgets(
      'cold loading is shared, and a cancelled deal never starts later',
      (tester) async {
        const channel = MethodChannel('mostly_fatal/card_audio');
        final waiting = Completer<void>();
        final calls = <MethodCall>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          (call) async {
            calls.add(call);
            if (call.method == 'load') await waiting.future;
            return null;
          },
        );
        final sounds = CardSounds()
          ..prepare()
          ..play(CardSounds.cues(opening, reduced: false))
          ..stop();
        waiting.complete();
        await tester.pump();
        expect(calls.map((c) => c.method), ['load', 'stop']);
        expect(calls.first.arguments, CardSounds.assets);
        sounds.play(CardSounds.chipCues(455));
        await tester.pump();
        expect(calls.last.method, 'play');
        expect(calls.last.arguments, {
          'assets/audio/red_clay_release.wav': 0,
          'assets/audio/red_clay_landing.wav': 455,
        });
        sounds.play(CardSounds.cues(flee, reduced: false));
        await tester.pump();
        expect(calls.last.method, 'play');
        expect(
          (calls.last.arguments as Map).keys,
          CardSounds.cues(flee, reduced: false).keys,
        );
        sounds.dispose();
        await tester.pump();
        expect(calls.map((c) => c.method), [
          'load',
          'stop',
          'play',
          'play',
          'stop',
          'dispose',
        ]);
      },
    );
  }
}
