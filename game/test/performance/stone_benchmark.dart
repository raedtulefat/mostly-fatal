// Run explicitly with flutter test -r expanded test/performance/stone_benchmark.dart.
// Stop at paint to measure the widget and carving work, without GPU readback.
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/menus/menu_style.dart';
import 'package:mostly_fatal/ui/modal.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_button.dart';
import 'package:mostly_fatal/ui/stone.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum _Workload { unchanged, pressRelease, adjustEdges }

// POSIX clock() reports accumulated process CPU time in microseconds on
// macOS and Linux. The Flutter widget test clock advances simulated time.
int Function() _processClock() {
  final libc = DynamicLibrary.process();
  const darwinClock = r'clock$UNIX2003';
  final name = libc.providesSymbol(darwinClock) ? darwinClock : 'clock';
  return libc.lookupFunction<Long Function(), int Function()>(name);
}

void main() {
  _benchmark(false);
  _benchmark(true);
}

void _benchmark(bool dynamicSlabs) {
  final mode = dynamicSlabs ? 'dynamic' : 'pre-rendered';
  testWidgets('Stone menu CPU, resident memory and repaints ($mode)', (
    tester,
  ) async {
    const seed = 734972;
    const sampleEvery = 10;
    final version = jsonDecode(File('assets/version.json').readAsStringSync());
    final cpuMicros = _processClock();
    SharedPreferences.setMockInitialValues({
      'stone.seed': seed,
      'stone.dynamicSlabs': dynamicSlabs,
    });
    await tester.runAsync(stone.load);
    expect(
      stone.program,
      isNotNull,
      reason: 'Benchmark requires the stone shader',
    );
    expect(stone.seed, seed);
    expect(stone.dynamicSlabs, dynamicSlabs);
    var presses = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Modal(
            title: 'Game Menu',
            onClose: () {},
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PixelBorderButton(
                  label: 'Settings',
                  onPressed: () => presses++,
                ),
                const PixelBorderButton(label: 'Continue'),
                PixelBorderButton(
                  label: 'Delete',
                  fillColor: menuFillDelete,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.byType(PixelBorderButton).first;
    final target = tester.getCenter(button);
    final gesture = await tester.createGesture();
    final paints = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is StonePainter,
    );
    final boundaries = [
      for (final element in paints.evaluate())
        element.findAncestorRenderObjectOfType<RenderRepaintBoundary>()!,
    ];
    expect(boundaries.toSet(), hasLength(4));
    final pressedBoundary = tester.renderObject<RenderRepaintBoundary>(
      find.descendant(of: button, matching: find.byType(RepaintBoundary)),
    );
    // Each boundary retains its recorded picture layer until it is repainted.
    final pictures = [for (final b in boundaries) b.debugLayer!.firstChild!];
    final samples = <Map<String, Object>>[];
    Future<void> measure(_Workload work, int frames, int round) async {
      final before = presses;
      final generatedBefore = StonePainter.debugGenerations;
      final referencedBefore = StonePainter.debugReferences;
      final repaints = List.filled(boundaries.length, 0);
      final startRss = ProcessInfo.currentRss;
      var peakRss = startRss;
      final startCpu = cpuMicros();
      final wall = Stopwatch()..start();
      for (var i = 0; i < frames; i++) {
        switch (work) {
          case _Workload.unchanged:
            tester.binding.scheduleFrame();
          case _Workload.pressRelease:
            if (i.isEven) {
              await gesture.down(target);
            } else {
              await gesture.up();
            }
          case _Workload.adjustEdges:
            final edge = Carving.edge;
            final phase = (edge.initial + i + 1) % (2 * edge.limit);
            stone.change(edge, edge.limit - (edge.limit - phase).abs());
        }
        // Advance past the tap-down deadline without sleeping in real time.
        await tester.pump(const Duration(milliseconds: 150), EnginePhase.paint);
        for (var j = 0; j < boundaries.length; j++) {
          final picture = boundaries[j].debugLayer!.firstChild!;
          if (!identical(pictures[j], picture)) repaints[j]++;
          pictures[j] = picture;
        }
        if ((i + 1) % sampleEvery == 0) {
          peakRss = math.max(peakRss, ProcessInfo.currentRss);
        }
      }
      wall.stop();
      final cpu = cpuMicros() - startCpu;
      final endRss = ProcessInfo.currentRss;
      expect(cpu, greaterThan(0));
      expect(startRss, greaterThan(0));
      expect(endRss, greaterThan(0));
      expect(
        presses - before,
        work == _Workload.pressRelease ? frames ~/ 2 : 0,
      );
      expect(repaints, [
        for (final boundary in boundaries)
          switch (work) {
            _Workload.unchanged => 0,
            _Workload.pressRelease => boundary == pressedBoundary ? frames : 0,
            _Workload.adjustEdges => dynamicSlabs ? frames : 0,
          },
      ]);
      final count = repaints.reduce((a, b) => a + b);
      final generated = StonePainter.debugGenerations - generatedBefore;
      final referenced = StonePainter.debugReferences - referencedBefore;
      expect(generated, dynamicSlabs ? count : 0);
      expect(referenced, dynamicSlabs ? 0 : count);
      if (round == 0) return;
      peakRss = math.max(peakRss, endRss);
      samples.add({
        'case': work.name,
        'round': round,
        'frames': frames,
        'repaints': count,
        'generated': generated,
        'referenced': referenced,
        'cpuUs': cpu,
        'cpuUsPerFrame': cpu / frames,
        'wallUs': wall.elapsedMicroseconds,
        'rssStartBytes': startRss,
        'rssEndBytes': endRss,
        'rssSampledPeakBytes': peakRss,
      });
    }

    const cases = _Workload.values;
    // Complete full sweeps so every workload starts at the default carving.
    final frames = 2 * Carving.edge.limit * 10;
    for (final work in cases) {
      await measure(work, frames, 0);
    }
    // Rotate the order so each workload runs first once.
    for (var i = 0; i < cases.length; i++) {
      for (var j = 0; j < cases.length; j++) {
        await measure(cases[(i + j) % cases.length], frames, i + 1);
      }
    }
    // Keep all console and disk I/O outside the measurement rounds.
    final summary = <String, Map<String, num>>{};
    for (final work in cases) {
      final rows = samples.where((row) => row['case'] == work.name);
      final times = rows.map((row) => row['cpuUsPerFrame'] as double).toList()
        ..sort();
      final median = times[times.length ~/ 2];
      final peak = rows
          .map((row) => row['rssSampledPeakBytes'] as int)
          .reduce(math.max);
      final count = rows.fold(0, (n, row) => n + (row['repaints'] as int));
      final generated = rows.fold(0, (n, row) => n + (row['generated'] as int));
      final referenced = rows.fold(
        0,
        (n, row) => n + (row['referenced'] as int),
      );
      summary[work.name] = {
        'medianCpuUsPerFrame': median,
        'rssSampledPeakBytes': peak,
        'repaints': count,
        'generated': generated,
        'referenced': referenced,
      };
      print(
        '$mode ${work.name} | median ${median.toStringAsFixed(1)} CPU µs/frame | '
        'sampled peak RSS ${(peak / 1048576).toStringAsFixed(2)} MiB | '
        '$count repaints in ${frames * rows.length} frames | '
        '$generated generated, $referenced pre-rendered',
      );
    }
    final log = File('build/benchmarks/stone.jsonl');
    log.parent.createSync(recursive: true);
    final report = jsonEncode({
      'utc': DateTime.now().toUtc().toIso8601String(),
      'version': version['version'],
      'mode': mode,
      'abi': Abi.current().toString(),
      'dart': Platform.version,
      'seed': seed,
      'stage': 'flutter_test.paint',
      'warmupFramesPerCase': frames,
      'rssSampleEveryFrames': sampleEvery,
      'summary': summary,
      'samples': samples,
    });
    log.writeAsStringSync('$report\n', mode: FileMode.append, flush: true);
    print('Stone benchmark ${version['version']} logged to ${log.path}');
  }, skip: !Platform.isMacOS && !Platform.isLinux);
}
