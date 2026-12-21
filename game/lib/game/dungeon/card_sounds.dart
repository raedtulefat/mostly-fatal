import 'dart:async';

import 'package:flutter/foundation.dart';

import '../platform/card_audio_native.dart'
    if (dart.library.js_interop) '../platform/card_audio_web.dart';
import 'card_motion.dart';
import 'run.dart';

enum _Handling {
  pickup,
  table,
  contact,
  reject;

  List<String> get paths => [
    for (var i = 1; i <= 4; i++) 'assets/audio/card_${name}_$i.wav',
  ];
}

/// Use every recording before reshuffling, including across room changes.
class _Takes {
  _Takes(this.sound);
  final _Handling sound;
  final _remaining = <String>[];
  String? _last;

  String next() {
    if (_remaining.isEmpty) {
      _remaining
        ..addAll(sound.paths)
        ..shuffle();
      if (_remaining.last == _last) {
        _remaining.insert(0, _remaining.removeLast());
      }
    }
    return _last = _remaining.removeLast();
  }
}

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
  final _pickup = _Takes(_Handling.pickup);
  final _table = _Takes(_Handling.table);
  final _contact = _Takes(_Handling.contact);
  final _reject = _Takes(_Handling.reject);
  static final assets = [
    for (final group in [_flick, _return])
      for (var i = 1; i <= 4; i++) '${group}_$i.wav',
    _release,
    _landing,
    for (final sound in _Handling.values) ...sound.paths,
  ];

  void pickUp() => play({_pickup.next(): 0});

  void putBack({required int durationMs, required bool rejected}) {
    // Even without the return animation, let the rejection sound first.
    final landing = rejected && durationMs == 0 ? 120 : durationMs;
    play({if (rejected) _reject.next(): 0, _table.next(): landing});
  }

  void resolve(MoveKind move) {
    switch (move) {
      case MoveKind.equip:
      case MoveKind.heal:
      case MoveKind.barehanded:
        play({_table.next(): 0});
      case MoveKind.attack:
      case MoveKind.equipAndAttack:
        play({_contact.next(): 0});
      case MoveKind.flee:
        break;
    }
  }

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
      // Leave space for the preceding drop or the chip and slide.
      final dealAt = switch (motion.flights.first.kind) {
        FlightKind.deal => 0,
        FlightKind.tuck => 240,
        _ => 120,
      };
      return {
        if (tucked > 0) _landing: 0,
        if (tucked > 0) '${_return}_1.wav': 120,
        if (dealt > 0) '${_flick}_1.wav': dealAt,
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
    // A quick drop can overlap its pickup, and the next deal can start
    // while the last move is still sounding. Only stop cancels these cues.
    final generation = _generation;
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
