import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/game.dart';
import 'package:mostly_fatal/menus/launch_message.dart';
import 'package:mostly_fatal/menus/menu_overlay.dart';
import 'package:mostly_fatal/settings/game_settings_controller.dart';
import 'package:mostly_fatal/settings/settings_storage.dart';
import 'package:mostly_fatal/ui/modal.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'A fresh game uses built-in defaults without writing preferences',
    () async {
      final storage = SettingsStorage();
      final settings = GameSettingsController(storage);
      await settings.load();
      await loadReadingSpeed();

      expect(secondsPerWord.value, .35);
      expect(settings.snapshot(), {
        GameSettingToggle.cardSounds: true,
        GameSettingToggle.developerMode: true,
        GameSettingToggle.promptBanner: false,
        GameSettingToggle.debugEnabled: true,
        GameSettingToggle.debugInfoText: true,
        GameSettingToggle.debugRenderCounter: true,
        GameSettingToggle.debugGameLogs: true,
        GameSettingToggle.debugGameboardOutline: true,
        GameSettingToggle.debugScreenTiles: true,
      });
      expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);

      await settings.set(GameSettingToggle.debugScreenTiles, false);
      SharedPreferences.resetStatic();
      expect(await storage.load(), {'debugScreenTiles': false});
      final reopened = GameSettingsController(storage);
      await reopened.load();
      expect(reopened.get(GameSettingToggle.debugScreenTiles), isFalse);
      expect(reopened.get(GameSettingToggle.debugGameLogs), isTrue);
    },
  );

  Future<ShellGame> start(WidgetTester tester) async {
    final game = ShellGame();
    var ready = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MenuOverlay(game: game, onReady: () => ready = true),
        ),
      ),
    );
    expect(find.byType(Modal), findsNothing);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(ready, isTrue);
    expect(find.byType(Modal), findsNothing);
    return game;
  }

  testWidgets(
    'Game defaults apply before the platform opens its first screen',
    (tester) async {
      final game = await start(tester);
      expect(game.gameMode, kIsWeb ? GameMode.mainMenu : GameMode.playing);
      expect(find.byKey(const ValueKey('qa-focus-banner')), findsNothing);
      expect(
        game.debugUiState,
        const DebugUiState(
          infoText: true,
          renderCounter: true,
          gameLogs: true,
          gameboardOutline: true,
          screenTiles: true,
        ),
      );
    },
  );

  testWidgets('Admin Settings opens on request and stays closed on relaunch', (
    tester,
  ) async {
    await SettingsStorage().save({'developerMode': false});
    await start(tester);
    final admin = find.text('Admin Settings');
    await tester.ensureVisible(admin);
    await tester.tap(admin);
    await tester.pump();
    expect(tester.widget<Modal>(find.byType(Modal)).title, 'Admin Settings');
    expect(find.text('Board floor'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    SharedPreferences.resetStatic();
    final reopened = await start(tester);
    expect(reopened.gameMode, GameMode.mainMenu);
    expect(find.text('Start New Run'), findsOneWidget);
    expect(admin, findsOneWidget);
  });

  testWidgets('Saved choices override only the selected game defaults', (
    tester,
  ) async {
    await SettingsStorage().save({
      'developerMode': false,
      'debugGameLogs': false,
      'debugRenderCounter': false,
    });
    final game = await start(tester);
    expect(game.gameMode, GameMode.mainMenu);
    expect(game.debugUiState.gameLogs, isFalse);
    expect(game.debugUiState.renderCounter, isFalse);
    expect(game.debugUiState.infoText, isTrue);
    expect(game.debugUiState.screenTiles, isTrue);
  });

  testWidgets('An existing master debug switch still hides all displays', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'settings.toggles': <String>['debugEnabled=false', 'developerMode=false'],
    });
    final game = await start(tester);
    expect(game.gameMode, GameMode.mainMenu);
    expect(game.debugUiState.anyEnabled, isFalse);
    expect(await SettingsStorage().load(), {
      'debugEnabled': false,
      'developerMode': false,
    });
  });

  testWidgets('Escape can hide the debug display while dismissing QA focus', (
    tester,
  ) async {
    await SettingsStorage().save({'promptBanner': true});
    final game = await start(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(game.debugUiState.anyEnabled, isFalse);
    expect(await SettingsStorage().load(), {'promptBanner': false});
  });
}
