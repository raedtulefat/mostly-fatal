import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

class CardAudio {
  // Decode off the live device so the first gesture can unlock it immediately.
  late final _decoder = web.OfflineAudioContext(1.toJS, 1, 48000);
  final _samples = <String, web.AudioBuffer>{};
  final _loading = <String, Future<void>>{};
  final _voices = <web.AudioBufferSourceNode>{};
  web.AudioContext? _context;
  Future<void>? _resuming;
  int _generation = 0;
  static const _gestures = [
    'pointerdown',
    'pointerup',
    'touchend',
    'keydown',
    'click',
  ];
  late final _unlock = ((web.Event _) {
    // Create or resume the real device inside a browser user gesture.
    try {
      if (_context?.state == 'closed') {
        _context = null;
        _voices.clear();
      }
      final audio = _context ??= web.AudioContext();
      if (audio.state != 'running') {
        _resuming = audio.resume().toDart.then<void>((_) {}, onError: (_) {});
      }
    } catch (_) {
      // The next gesture may succeed, e.g. after an interruption.
    }
  }).toJS;

  Future<void> load(List<String> paths) async {
    for (final event in _gestures) {
      web.window.addEventListener(event, _unlock, true.toJS);
    }
    // A slow or missing recording must not hold up the other sounds.
    for (final path in paths) {
      if (!_samples.containsKey(path)) unawaited(_load(path));
    }
  }

  Future<void> _load(String path) => _loading.putIfAbsent(path, () async {
    try {
      final data = await rootBundle.load(path);
      // decodeAudioData takes ownership of its input.
      final copy = Uint8List.fromList(Uint8List.sublistView(data));
      final clip = await _decoder.decodeAudioData(copy.buffer.toJS).toDart;
      if (_loading.containsKey(path)) _samples[path] = clip;
    } catch (error) {
      // The next use retries just this clip, even in the same tab.
      debugPrint('Card audio unavailable ($path): $error');
    } finally {
      _loading.remove(path);
    }
  });

  static const _graceMs = 40;

  Future<void> play(Map<String, int> cues) async {
    final audio = _context;
    if (audio == null || cues.isEmpty) return;
    final generation = _generation;
    final clock = Stopwatch()..start();
    // Safari may still be waking the device when the deal starts. Allow
    // sounds to load in parallel with that gesture, up to the final beat.
    final wake = audio.state == 'running'
        ? null
        : _resuming?.timeout(
            Duration(milliseconds: cues.values.reduce(math.max) + _graceMs),
            onTimeout: () {},
          );
    double? start = wake == null ? audio.currentTime : null;
    await Future.wait(
      cues.entries.map((cue) async {
        // A cached sound on a running device must start in this frame.
        if (!_samples.containsKey(cue.key)) await _load(cue.key);
        if (wake != null) await wake;
        final clip = _samples[cue.key];
        if (clip == null ||
            generation != _generation ||
            audio.state != 'running' ||
            clock.elapsedMilliseconds > cue.value + _graceMs) {
          return;
        }
        start ??=
            audio.currentTime -
            clock.elapsedMicroseconds / Duration.microsecondsPerSecond;
        final when = start! + cue.value / 1000;
        final voice = audio.createBufferSource()..buffer = clip;
        voice.onended = ((web.Event _) {
          _voices.remove(voice);
          voice.disconnect();
        }).toJS;
        voice.connect(audio.destination);
        voice.start(math.max(0, when));
        _voices.add(voice);
      }),
    );
  }

  void _silence() {
    _generation++;
    for (final voice in _voices) {
      voice.onended = null;
      voice.stop();
      voice.disconnect();
    }
    _voices.clear();
  }

  Future<void> stop() async => _silence();

  Future<void> dispose() async {
    for (final event in _gestures) {
      web.window.removeEventListener(event, _unlock, true.toJS);
    }
    _silence();
    _loading.clear();
    _samples.clear();
    await _context?.close().toDart;
  }
}
