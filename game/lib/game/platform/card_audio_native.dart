import 'package:flutter/services.dart';

/// Submit the whole deal at once. Native playback does not depend on the
/// Flutter frame rate and can stop all pending cards in a single call.
class CardAudio {
  static const _channel = MethodChannel('mostly_fatal/card_audio');

  Future<void> load(List<String> paths) => _channel.invokeMethod('load', paths);
  Future<void> play(Map<String, int> cues) =>
      _channel.invokeMethod('play', cues);
  Future<void> stop() => _channel.invokeMethod('stop');
  Future<void> dispose() => _channel.invokeMethod('dispose');
}
