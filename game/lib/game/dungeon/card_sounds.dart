import 'dart:async';

import 'package:flutter/foundation.dart';

import '../platform/card_audio_native.dart'
    if (dart.library.js_interop) '../platform/card_audio_web.dart';
import 'card_motion.dart';

/// Each take has its own voice so neighbouring cards can overlap.
class CardSounds {
  final _output = CardAudio();
  Future<void>? _loading;
  bool _ready = false;
  int _generation = 0;
  bool _playing = false;
  bool _disposed = false;

  static const _flick = 'assets/audio/dealer_flick';
  static const _return = 'assets/audio/old_parchment';
  static const _release = 'assets/audio/red_clay_release.wav';
  static const _landing = 'assets/audio/red_clay_landing.wav';
  static final assets = [
    for (final group in [_flick, _return])
      for (var i = 1; i <= 4; i++) '${group}_$i.wav',
    _release,
    _landing,
  ];

  // A tap and a flick throw the same chip. Only the time in the air changes.
  static Map<String, int> chipCues(int flightMs) => {
    _release: 0,
    _landing: flightMs,
  };

  // Align the loudest part of each take with the flip or the slide under
  // the deck. The two recordings have 61 ms and 43 ms of lead-in.
  static Map<String, int> cues(TableMotion motion, {required bool reduced}) {
    final result = <String, int>{};
    var dealt = 0, tucked = 0;
    for (final f in motion.flights) {
      final deal = f.kind == FlightKind.deal;
      if (!deal && f.kind != FlightKind.tuck) continue;
      final path = deal ? _flick : _return;
      final take = deal ? ++dealt : ++tucked;
      final offset = deal
          ? (f.duration * CardFlight.dealTurnEnd / 2).round() - 61
          : (f.duration * CardFlight.tuckPoint).round() - 43;
      result['${path}_$take.wav'] = f.start + offset.clamp(0, f.duration);
    }
    // Reduced motion skips the throw. Sound the landing on an accepted
    // flee and keep the return and deal to one card each.
    if (reduced && result.isNotEmpty) {
      return {
        if (tucked > 0) _landing: 0,
        if (tucked > 0) '${_return}_1.wav': 120,
        if (dealt > 0) '${_flick}_1.wav': tucked == 0 ? 0 : 240,
      };
    }
    return result;
  }

  void prepare() {
    if (_disposed) return;
    _loading ??= _attempt(() async {
      await _output.load(assets);
      _ready = true;
    });
  }

  void play(Map<String, int> sounds) {
    if (_disposed || sounds.isEmpty) return;
    prepare();
    final generation = ++_generation;
    _playing = true;
    // Submit ready clips in the same frame that starts the board clock.
    if (_ready) {
      unawaited(_attempt(() => _output.play(sounds)));
      return;
    }
    final clock = Stopwatch()..start();
    unawaited(
      _loading!.then((_) {
        if (!_ready || generation != _generation) return;
        final elapsed = clock.elapsedMilliseconds;
        // A cold audio device must never delay the board or replay missed beats.
        final pending = {
          for (final e in sounds.entries)
            if (e.value + 40 >= elapsed)
              e.key: (e.value - elapsed).clamp(0, e.value),
        };
        if (pending.isNotEmpty) {
          unawaited(_attempt(() => _output.play(pending)));
        }
      }),
    );
  }

  void stop() {
    if (!_playing) return;
    _playing = false;
    _generation++;
    unawaited(_attempt(_output.stop));
  }

  void dispose() {
    _disposed = true;
    stop();
    if (_loading != null) unawaited(_attempt(_output.dispose));
  }

  Future<void> _attempt(Future<void> Function() operation) async {
    try {
      await operation();
    } catch (error) {
      debugPrint('Card audio unavailable: $error');
    }
  }
}
