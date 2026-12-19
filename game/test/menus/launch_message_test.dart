import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/menus/launch_message.dart';

void main() {
  test('approved launch timing', () {
    expect(approvedLaunchMessages.toSet(), hasLength(11));
    expect(readingTime(.35), const Duration(milliseconds: 6650));
  });
  for (final slow in [false, true]) {
    testWidgets('wait for reading and loading, slow=$slow', (tester) async {
      final ready = Completer<void>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: LaunchMessage(ready: ready.future)),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();
      final line = tester.widget<Text>(find.byType(Text)).data!;
      expect(approvedLaunchMessages, contains(line));
      if (!slow) ready.complete();
      await tester.tap(find.byType(Text), warnIfMissed: false);
      await tester.pump(const Duration(seconds: 6));
      expect(find.text(line), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      if (slow) {
        await tester.pump(const Duration(seconds: 3));
        expect(find.text(line), findsOneWidget);
        ready.complete();
      }
      await tester.pumpAndSettle();
      expect(find.text(line), findsNothing);
    });
  }
}
