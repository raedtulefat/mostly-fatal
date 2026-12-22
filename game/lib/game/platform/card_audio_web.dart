import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

class CardAudio {
  final _samples = <String, web.AudioBuffer>{};
  final _voices = <web.AudioBufferSourceNode>{};
  web.AudioContext? _context;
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
      final audio = _context ??= web.AudioContext();
      if (audio.state != 'running') {
        unawaited(audio.resume().toDart.then<void>((_) {}, onError: (_) {}));
      }
    } catch (_) {
      // The next gesture may succeed, e.g. after an interruption.
    }
  }).toJS;

  Future<void> load(List<String> paths) async {
    for (final event in _gestures) {
      web.window.addEventListener(event, _unlock, true.toJS);
    }
    // Offline decoding avoids starting a live audio device on page load.
    final decoder = web.OfflineAudioContext(1.toJS, 1, 48000);
    await Future.wait(
      paths.map((path) async {
        final data = await rootBundle.load(path);
        // decodeAudioData takes ownership of its input.
        final copy = Uint8List.fromList(Uint8List.sublistView(data));
        _samples[path] = await decoder.decodeAudioData(copy.buffer.toJS).toDart;
      }),
    );
  }

  Future<void> play(Map<String, int> cues) async {
    final audio = _context;
    if (audio == null || audio.state != 'running') return;
    final start = audio.currentTime;
    for (final cue in cues.entries) {
      final clip = _samples[cue.key];
      if (clip == null) continue;
      final voice = audio.createBufferSource()..buffer = clip;
      voice.onended = ((web.Event _) {
        _voices.remove(voice);
        voice.disconnect();
      }).toJS;
      voice.connect(audio.destination);
      voice.start(start + cue.value / 1000);
      _voices.add(voice);
    }
  }

  void _silence() {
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
    _samples.clear();
    await _context?.close().toDart;
  }
}
