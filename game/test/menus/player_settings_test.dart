import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/menus/settings_menu.dart';

void main() {
  testWidgets('Player tabs switch independently of admin controls', (
    tester,
  ) async {
    var enabled = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: StatefulBuilder(
              builder: (context, update) => PlayerSettingsMenu(
                cardSounds: enabled,
                onSoundChanged: (value) => update(() => enabled = value),
              ),
            ),
          ),
        ),
      ),
    );
    final controller = DefaultTabController.of(
      tester.element(find.byType(TabBar)),
    );
    const labels = ['Gameplay', 'Sound', 'Credits'];
    for (final (index, label) in labels.indexed) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(controller.index, index);
      if (label == 'Sound') {
        expect(find.text('Card and chip sounds'), findsOneWidget);
        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        expect(enabled, isFalse);
      } else {
        expect(find.text('Card and chip sounds'), findsNothing);
      }
      expect(find.text('Developer mode'), findsNothing);
    }
  });
}
