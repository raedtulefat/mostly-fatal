import 'dart:async';
import 'dart:math' show max;
import 'dart:typed_data';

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

class _Recorder extends CardSounds {
  final clips = <String>[];

  @override
  void play(Map<String, int> sounds) => clips.addAll(sounds.keys);
}

const _handling = ['pickup', 'table', 'contact', 'reject'];

List<String> _takes(String group) => [
  for (var i = 1; i <= 4; i++) 'assets/audio/card_${group}_$i.wav',
];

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

  test('preload the selected deals, chip and all four handling sets', () {
    expect(
      CardSounds.assets,
      unorderedEquals({
        ...CardSounds.cues(flee, reduced: false).keys,
        ...CardSounds.chipCues(520).keys,
        for (final group in _handling) ..._takes(group),
      }),
    );
    expect(CardSounds.assets, hasLength(26));
  });

  test('each set cycles independently and avoids back-to-back repeats', () {
    final audio = _Recorder();
    for (var i = 0; i < 40; i++) {
      audio.pickUp();
      audio.resolve(i.isEven ? MoveKind.equipAndAttack : MoveKind.attack);
      audio.putBack(durationMs: 215, rejected: true);
      audio.putBack(durationMs: 215, rejected: false);
      audio.resolve(MoveKind.equip);
      audio.resolve(i.isEven ? MoveKind.heal : MoveKind.barehanded);
      audio.resolve(MoveKind.flee);
    }
    expect(audio.clips, hasLength(40 * 7));
    for (final group in _handling) {
      final paths = _takes(group);
      final clips = audio.clips.where(paths.contains).toList();
      expect(clips, hasLength(group == 'table' ? 160 : 40));
      for (var i = 0; i < clips.length; i += 4) {
        expect(clips.sublist(i, i + 4), unorderedEquals(paths));
        if (i > 0) expect(clips[i], isNot(clips[i - 1]));
      }
    }
  });

  if (!kIsWeb) {
    test('bundled takes are distinct with headroom for a quick drop', () async {
      final peaks = <String, int>{};
      final recordings = <int>{};
      for (final group in _handling) {
        for (final path in _takes(group)) {
          final wave = await rootBundle.load(path);
          // The shipped mixes are mono PCM16 with a standard 44-byte header.
          expect(wave.getUint16(22, Endian.little), 1);
          expect(wave.getUint16(34, Endian.little), 16);
          final samples = Int16List.sublistView(wave, 44);
          expect(recordings.add(Object.hashAll(samples)), isTrue, reason: path);
          final peak = samples.map((sample) => sample.abs()).reduce(max);
          expect(peak, greaterThan(0));
          peaks[group] = max(peaks[group] ?? 0, peak);
        }
      }
      for (final drop in ['table', 'contact', 'reject']) {
        expect(peaks['pickup']! + peaks[drop]!, lessThan(32768), reason: drop);
      }
    });

    testWidgets('quick pickup and drop share a load and both play', (
      tester,
    ) async {
      const channel = MethodChannel('mostly_fatal/card_audio');
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        calls.add(call);
        return null;
      });
      final sounds = CardSounds()
        ..pickUp()
        ..resolve(MoveKind.heal);
      await tester.pump();
      expect(calls.map((c) => c.method), ['load', 'play', 'play']);
      expect((calls[1].arguments as Map).keys.single, isIn(_takes('pickup')));
      expect((calls[2].arguments as Map).keys.single, isIn(_takes('table')));
      sounds.dispose();
      await tester.pump();
    });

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
