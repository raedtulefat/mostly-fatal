import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/game.dart';
import 'package:mostly_fatal/menus/hanging_title.dart';
import 'package:mostly_fatal/menus/main_menu_overlay.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_button.dart';

void main() {
  testWidgets('Reduce Motion stops the sign and ignores nudges', (
    tester,
  ) async {
    Widget sign(bool reduced) => MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: const Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(
          width: 390,
          height: 240,
          child: HangingTitle(topInset: 32),
        ),
      ),
    );
    await tester.pumpWidget(sign(false));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpWidget(sign(true));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(HangingTitle), warnIfMissed: false);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('Main menu groups records and only enables available actions', (
    tester,
  ) async {
    final calls = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MainMenuOverlay(
            game: ShellGame(),
            onSettingsTap: () => calls.add('Settings'),
            onAdminSettingsTap: () => calls.add('Admin Settings'),
            runWithLoading: <T>(Future<T> Function() task) async {
              calls.add('Start New Run');
              return null;
            },
          ),
        ),
      ),
    );
    final title = find.bySemanticsLabel(
      'Mostly Fatal. An Entirely Avoidable Adventure',
    );
    expect(title, findsOneWidget);
    expect(
      tester.getBottomLeft(title).dy,
      lessThan(tester.getTopLeft(find.text('Start New Run')).dy),
    );
    final buttons = tester
        .widgetList<PixelBorderButton>(find.byType(PixelBorderButton))
        .toList();
    expect(buttons.map((b) => b.label), [
      'Start New Run',
      'Continue',
      'How to Play',
      'Records',
      'Daily Misfortune',
      'Settings',
      'Admin Settings',
    ]);
    const enabled = ['Start New Run', 'Settings', 'Admin Settings'];
    for (final button in buttons) {
      expect(button.onPressed != null, enabled.contains(button.label));
      expect(button.fillColor, buttons.first.fillColor);
      final target = find.text(button.label);
      await tester.ensureVisible(target);
      await tester.pump();
      await tester.tap(target);
    }
    expect(calls, enabled);
  });
}
