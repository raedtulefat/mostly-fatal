import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/game.dart' hide GameMode;
import 'package:mostly_fatal/game/game_mode.dart';
import 'package:mostly_fatal/game/dungeon/board.dart';
import 'package:mostly_fatal/game/dungeon/session.dart';
import 'package:mostly_fatal/menus/menu_overlay.dart';
import 'package:mostly_fatal/settings/settings_storage.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

Finder key(String name) => find.byKey(ValueKey(name));

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

Future<void> press(WidgetTester tester, Finder button) async {
  await tester.ensureVisible(button);
  await tester.pump();
  await tester.tap(button);
  await settle(tester);
}

Future<void> drop(WidgetTester tester, String source, String target) async {
  final from = tester.getCenter(key('spot-$source'));
  final to = tester.getCenter(key('spot-$target'));
  final gesture = await tester.startGesture(from);
  await gesture.moveTo(to);
  await tester.pump();
  await gesture.up();
  await settle(tester);
}

Future<ShellGame> boot(WidgetTester tester, DungeonSession session) async {
  final game = ShellGame(session: session);
  var ready = false;
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MenuOverlay(game: game, onReady: () => ready = true),
      ),
    ),
  );
  await settle(tester);
  expect(ready, isTrue);
  if (kIsWeb) {
    await tester.tapAt(const Offset(4, 120));
    await settle(tester);
  }
  return game;
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SettingsStorage().save({'developerMode': false});
  });

  testWidgets('start, play, quit, cold resume, keep or replace a live run', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final session = DungeonSession(deal: firstRoom);
    final game = await boot(tester, session);
    expect(game.gameMode, GameMode.mainMenu);
    expect(find.text('No saved run'), findsOneWidget);
    await press(tester, find.text('Start New Run'));
    expect(find.byType(DungeonBoard), findsOneWidget);
    await drop(tester, 'second', 'first');
    expect(session.run!.hp, 18);
    await press(tester, key('game-menu'));
    expect(find.text('Game Menu'), findsOneWidget);
    await press(tester, find.text('How to Play'));
    expect(find.text('How to play'), findsOneWidget);
    await press(tester, find.text('Close'));
    await press(tester, find.text('Quit to Menu'));
    expect(find.text('Room 1 · 18 HP'), findsOneWidget);
    await press(tester, find.text('Start New Run'));
    await press(tester, find.text('Keep current run'));
    expect(session.run!.played, 2);
    await tester.pumpWidget(const SizedBox.shrink());
    await session.saved;
    session.dispose();
    SharedPreferences.resetStatic();
    final resumed = DungeonSession(deal: winningDeal);
    final reopened = await boot(tester, resumed);
    expect(reopened.gameMode, GameMode.mainMenu);
    expect(find.text('Room 1 · 18 HP'), findsOneWidget);
    await press(tester, find.text('Continue'));
    expect(find.text('2/3 played'), findsOneWidget);
    expect(resumed.run!.lastKill, card('Ogre'));
    await drop(tester, 'weapon', 'third');
    expect(resumed.run!.cards.first, card('Apple'));
    expect(resumed.run!.number, 2);
    await press(tester, key('game-menu'));
    await press(tester, find.text('Restart Run'));
    await press(tester, find.text('Keep current run'));
    await press(tester, find.text('Resume'));
    expect(resumed.run!.number, 2);
    await press(tester, key('game-menu'));
    await press(tester, find.text('Restart Run'));
    await press(tester, find.text('Start new run'));
    expect(resumed.run!.hp, 20);
    expect(resumed.run!.number, 1);
    expect(resumed.run!.weapon, isNull);
    expect(resumed.run!.cards.first, card('Dagger'));
    expect(find.text('Game Menu'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'practice runs two rooms on real cards and never touches the save',
    (tester) async {
      final session = DungeonSession(deal: winningDeal)..start();
      await session.saved;
      final prefs = await SharedPreferences.getInstance();
      final original = prefs.getString(DungeonSession.storageKey);
      final position = session.run;
      await boot(tester, session);
      await press(tester, find.text('How to Play'));
      expect(find.text('Practice'), findsOneWidget);
      expect(find.textContaining('Drag the Longsword'), findsOneWidget);
      await drop(tester, 'second', 'first');
      expect(find.text('18/20 HP'), findsOneWidget);
      await drop(tester, 'fourth', 'health');
      expect(find.text('20/20 HP'), findsOneWidget);
      expect(find.bySemanticsLabel('Bread, health, power 4'), findsOneWidget);
      await drop(tester, 'weapon', 'second');
      expect(find.text('19/20 HP'), findsOneWidget);
      await drop(tester, 'third', 'health');
      await drop(tester, 'weapon', 'first');
      expect(find.text('Practice complete'), findsOneWidget);
      await press(tester, find.text('Try again'));
      await press(tester, key('game-menu'));
      await press(tester, find.text('Main menu'));
      expect(find.text('Continue'), findsOneWidget);
      expect(session.run, same(position));
      expect(prefs.getString(DungeonSession.storageKey), original);
      await press(tester, find.text('Continue'));
      expect(session.run!.cards.first, card('Dagger'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'death clears Continue, replay starts fresh and cannot resume a loss',
    (tester) async {
      final session = DungeonSession(
        deal: () => withOpening(['Ancient Dragon', 'Ogre']),
      );
      await boot(tester, session);
      await press(tester, find.text('Start New Run'));
      for (final action in ['play-again', 'result-menu']) {
        await drop(tester, 'first', 'hands');
        await drop(tester, 'second', 'hands');
        expect(find.text('Defeat'), findsOneWidget);
        expect(find.text('Score -188'), findsOneWidget);
        await session.saved;
        expect(
          (await SharedPreferences.getInstance()).get(
            DungeonSession.storageKey,
          ),
          isNull,
        );
        await press(tester, key(action));
        expect(find.text('Start a new run?'), findsNothing);
      }
      expect(find.text('No saved run'), findsOneWidget);
      final button = tester.widget<PixelBorderButton>(
        find.ancestor(
          of: find.text('Continue'),
          matching: find.byType(PixelBorderButton),
        ),
      );
      expect(button.onPressed, isNull);
    },
  );

  testWidgets(
    'bad save stays intact until explicit replacement, even in developer mode',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await SettingsStorage().save({'developerMode': true});
      await prefs.setString(DungeonSession.storageKey, 'damaged');
      final game = await boot(tester, DungeonSession(deal: firstRoom));
      expect(game.gameMode, GameMode.mainMenu);
      expect(find.text('Save unreadable'), findsOneWidget);
      await press(tester, find.text('Start New Run'));
      await press(tester, find.text('Cancel'));
      expect(prefs.getString(DungeonSession.storageKey), 'damaged');
      await press(tester, find.text('Start New Run'));
      await press(tester, find.text('Start new run'));
      await game.session.saved;
      expect(game.gameMode, GameMode.playing);
      expect(
        RunCheckpoint.decode(prefs.getString(DungeonSession.storageKey)!)!
            .position
            .hp,
        20,
      );
    },
  );
  testWidgets('keyboard users can start, open the menu and inspect cards', (
    tester,
  ) async {
    final game = await boot(tester, DungeonSession(deal: firstRoom));
    Future<void> keyPress(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await settle(tester);
    }

    await keyPress(LogicalKeyboardKey.tab);
    await keyPress(LogicalKeyboardKey.enter);
    expect(game.gameMode, GameMode.playing);
    await keyPress(LogicalKeyboardKey.tab);
    await keyPress(LogicalKeyboardKey.tab);
    await keyPress(LogicalKeyboardKey.space);
    expect(find.text('Game Menu'), findsOneWidget);
    expect(find.semantics.byLabel('Ogre, monster, power 8'), findsNothing);
    await keyPress(LogicalKeyboardKey.escape);
    expect(find.text('Game Menu'), findsNothing);
    await keyPress(LogicalKeyboardKey.tab);
    await keyPress(LogicalKeyboardKey.tab);
    await keyPress(LogicalKeyboardKey.tab);
    await keyPress(LogicalKeyboardKey.enter);
    expect(find.byType(Dialog), findsOneWidget);
    await keyPress(LogicalKeyboardKey.escape);
    expect(find.byType(Dialog), findsNothing);
    expect(game.session.moves, isEmpty);
  });
  testWidgets('a failed write leaves the game playable and can be retried', (
    tester,
  ) async {
    final store = _IntermittentStore();
    final session = DungeonSession(
      deal: () => withOpening(['Ancient Dragon', 'Ogre']),
      store: store,
    );
    await boot(tester, session);
    await press(tester, find.text('Start New Run'));
    expect(session.saveFailed, isTrue);
    expect(find.textContaining('Couldn’t save'), findsOneWidget);
    await drop(tester, 'first', 'hands');
    expect(session.run!.hp, 6);
    store.available = true;
    await press(tester, find.textContaining('Tap to retry'));
    final saved = RunCheckpoint.decode(store.value!);
    expect(saved!.position.hp, 6);
    expect(session.saveFailed, isFalse);
    store.available = false;
    await drop(tester, 'second', 'hands');
    expect(find.text('Defeat'), findsOneWidget);
    expect(find.textContaining('Couldn’t clear'), findsOneWidget);
    store.available = true;
    await press(tester, find.textContaining('Couldn’t clear'));
    expect(store.value, isNull);
    expect(session.saveFailed, isFalse);
  });
  testWidgets('unavailable storage is distinct from a damaged save', (
    tester,
  ) async {
    final store = _IntermittentStore(denyReads: true);
    final session = DungeonSession(deal: firstRoom, store: store);
    await boot(tester, session);
    expect(find.text('Storage unavailable'), findsOneWidget);
    await press(tester, find.text('Start New Run'));
    expect(find.text('Local storage unavailable'), findsOneWidget);
    await press(tester, find.text('Start new run'));
    await drop(tester, 'second', 'first');
    await press(tester, key('game-menu'));
    await press(tester, find.text('Quit to Menu'));
    expect(find.text('Room 1 · 18 HP · Unsaved'), findsOneWidget);
    await press(tester, find.text('Continue'));
    expect(session.run!.played, 2);
    expect(session.run!.hp, 18);
    expect(store.value, isNull);
  });
}

class _IntermittentStore implements LocalRunStore {
  _IntermittentStore({this.denyReads = false});
  final bool denyReads;
  bool available = false;
  String? value;
  @override
  Future<String?> read() async {
    if (denyReads) throw StateError('storage unavailable');
    return value;
  }

  @override
  Future<bool> write(String? data) async {
    if (!available) throw StateError('storage unavailable');
    value = data;
    return true;
  }
}
