@TestOn('browser')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mostly_fatal/game/platform/card_audio_web.dart';
import 'package:web/web.dart' as web;

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  // A silent mono WAV, decoded by the browser just like a bundled recording.
  final wave = ByteData.sublistView(
    base64Decode(
      'UklGRkQAAABXQVZFZm10IBAAAAABAAEAgLsAAAB3AQACABAAZGF0YSAA'
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA==',
    ),
  );

  test(
    'a failed clip can be retried without waiting for the whole deck',
    () async {
      final requests = <String, int>{};
      final slow = Completer<ByteData>();
      final messenger = binding.defaultBinaryMessenger;
      messenger.setMockMessageHandler('flutter/assets', (message) async {
        final path = utf8.decode(Uint8List.sublistView(message!));
        final attempt = requests.update(path, (n) => n + 1, ifAbsent: () => 1);
        if (path == 'slow.wav') return slow.future;
        if (path == 'missing.wav' && attempt == 1) return null;
        return wave;
      });
      final audio = CardAudio();
      addTearDown(() async {
        slow.complete(wave);
        messenger.setMockMessageHandler('flutter/assets', null);
        await audio.dispose();
      });

      const paths = ['slow.wav', 'ready.wav', 'missing.wav'];
      await audio.load(paths).timeout(const Duration(seconds: 2));
      await Future<void>.delayed(Duration.zero);
      web.window.dispatchEvent(web.Event('click'));
      await audio.play({'ready.wav': 0, 'missing.wav': 100});
      expect(requests, {'slow.wav': 1, 'ready.wav': 1, 'missing.wav': 2});
      await audio.load(paths);
      expect(requests, {'slow.wav': 1, 'ready.wav': 1, 'missing.wav': 2});
    },
  );
}
