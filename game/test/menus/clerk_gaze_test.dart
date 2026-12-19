import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mostly_fatal/menus/clerk_gaze.dart';

void main() {
  test(
    'direct gaze lasts ten seconds and occupies about 20% of a long visit',
    () {
      final gaze = ClerkGaze(Random(731));
      var held = 0, total = 0, count = 0;
      final gaps = <int>{};
      var previous = 0;
      for (var tick = 0; tick < 360000; tick++) {
        final eyes = gaze.sample(tick / 20);
        if (gaze.locked) {
          expect(eyes, Offset.zero);
          held++;
          total++;
        } else if (held > 0) {
          expect(held, 200);
          gaps.add(tick - previous);
          previous = tick;
          held = 0;
          count++;
        }
      }
      expect(count, greaterThan(300));
      expect(gaps.length, greaterThan(100));
      expect(total / 360000, closeTo(.20, .01));
    },
  );
}
