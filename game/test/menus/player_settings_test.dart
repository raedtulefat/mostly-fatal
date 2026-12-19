import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/menus/settings_menu.dart';

void main() {
  testWidgets('Player tabs switch independently of admin controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SizedBox(width: 300, child: PlayerSettingsMenu())),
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
      expect(find.byType(Text), findsNWidgets(3));
    }
  });
}
