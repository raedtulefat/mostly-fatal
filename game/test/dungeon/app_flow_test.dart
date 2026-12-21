import 'dart:math' as math;

import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/game.dart' hide GameMode;
import 'package:mostly_fatal/game/game_mode.dart';
import 'package:mostly_fatal/game/dungeon/board.dart';
import 'package:mostly_fatal/game/dungeon/board_widgets.dart' show TableSurface;
import 'package:mostly_fatal/game/dungeon/session.dart';
import 'package:mostly_fatal/game/dungeon/table_flights.dart';
import 'package:mostly_fatal/menus/menu_overlay.dart';
import 'package:mostly_fatal/settings/board_floor.dart';
import 'package:mostly_fatal/settings/settings_storage.dart';
import 'package:mostly_fatal/ui/modal.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

Finder key(String name) => find.byKey(ValueKey(name));

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  final flights = tester.widgetList<TableFlights>(find.byType(TableFlights));
  final waitMs = flights.fold(
    950,
    (ms, f) => math.max(ms, f.motion.duration + 1),
  );
  await tester.pump(Duration(milliseconds: waitMs));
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
  await loadTableArt(tester, session.deal ?? firstRoom, includePractice: true);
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
  expect(find.byType(Modal), findsNothing);
  return game;
}

void expectCarvedPanel(String title) {
  expect(
    find.ancestor(of: find.text(title), matching: find.byType(StonePanel)),
    findsOneWidget,
  );
  expect(find.byType(AlertDialog), findsNothing);
  expect(find.byType(SimpleDialog), findsNothing);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SettingsStorage().save({'developerMode': false});
    await loadBoardFloor();
  });

  testWidgets('muting cards and the chip persists and keeps other settings', (
    tester,
  ) async {
    await boot(tester, DungeonSession(deal: firstRoom));
    await press(tester, find.text('Settings'));
    await press(tester, find.text('Sound'));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    await press(tester, find.byType(Switch));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    SharedPreferences.resetStatic();
    expect(await SettingsStorage().load(), {
      'developerMode': false,
      'cardSounds': false,
    });
    await boot(tester, DungeonSession(deal: firstRoom));
    await press(tester, find.text('Settings'));
    await press(tester, find.text('Sound'));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });

  test(
    'floor choices survive reload and missing or retired choices use stone',
    () async {
      final prefs = await SharedPreferences.getInstance();
      expect(boardFloor.value, BoardFloor.dungeonStone);
      expect(prefs.containsKey('boardFloor'), isFalse);
      await selectBoardFloor(BoardFloor.walnut);
      expect(prefs.getString('boardFloor'), 'walnut');
      await prefs.setString('boardFloor', 'unknown');
      await loadBoardFloor();
      expect(boardFloor.value, BoardFloor.dungeonStone);
      await prefs.setString('boardFloor', 'walnut');
      SharedPreferences.resetStatic();
      await loadBoardFloor();
      expect(boardFloor.value, BoardFloor.walnut);
      await selectBoardFloor(BoardFloor.dungeonStone);
      expect(
        (await SharedPreferences.getInstance()).getString('boardFloor'),
        'dungeonStone',
      );
      expect(await SettingsStorage().load(), {'developerMode': false});
    },
  );

  testWidgets(
    'admin can change the floor mid-run without moving or replaying cards',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final session = DungeonSession(deal: firstRoom);
      await boot(tester, session);
      Future<void> openAdmin() async {
        await press(tester, key('game-menu'));
        await press(tester, find.text('Admin Settings'));
        expect(find.text('Board floor'), findsOneWidget);
        expect(find.text('Dungeon stone'), findsOneWidget);
        expect(find.text('Walnut table'), findsOneWidget);
      }

      Future<void> returnToPlay() async {
        await tester.tapAt(const Offset(4, 120));
        await settle(tester);
      }

      void verifySurface(BoardFloor floor) {
        final boxes = tester.widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(TableSurface),
            matching: find.byType(DecoratedBox),
          ),
        );
        expect(
          boxes.map((box) => (box.decoration as BoxDecoration).image?.image),
          contains(AssetImage(floor.asset)),
        );
      }

      await press(tester, find.text('Start New Run'));
      verifySurface(BoardFloor.dungeonStone);
      await drop(tester, 'second', 'first');
      final position = session.run;
      final weapon = tester.getCenter(key('spot-weapon'));
      final monster = tester.getCenter(key('spot-third'));
      await session.saved;
      final prefs = await SharedPreferences.getInstance();
      final save = prefs.getString(DungeonSession.storageKey);
      await openAdmin();
      await press(tester, find.text('Walnut table'));
      await returnToPlay();
      verifySurface(BoardFloor.walnut);
      expect(session.run, same(position));
      expect(session.run!.hp, 18);
      expect(session.run!.played, 2);
      expect(prefs.getString(DungeonSession.storageKey), save);
      expect(tester.getCenter(key('spot-weapon')), weapon);
      expect(tester.getCenter(key('spot-third')), monster);
      await openAdmin();
      await press(tester, find.text('Dungeon stone'));
      await returnToPlay();
      verifySurface(BoardFloor.dungeonStone);
      expect(prefs.getString(DungeonSession.storageKey), save);
      await drop(tester, 'weapon', 'third');
      expect(session.run!.number, 2);
      expect(session.run!.lastKill, card('Skeleton'));
    },
  );

  testWidgets(
    'practice and guide scroll on a short phone and Escape resumes safely',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(568, 280);
      addTearDown(tester.view.reset);
      final game = await boot(tester, DungeonSession(deal: firstRoom));
      await press(tester, find.text('How to Play'));
      await press(tester, key('game-menu'));
      expectCarvedPanel('Practice');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(find.byType(StonePanel), findsNothing);
      await press(tester, key('game-menu'));
      await press(tester, find.text('How to play'));
      expectCarvedPanel('How to play');
      await tester.ensureVisible(find.text('Scoring'));
      await tester.pump();
      expect(find.text('Scoring').hitTestable(), findsOneWidget);
      await press(tester, find.text('Close'));
      await press(tester, key('game-menu'));
      await press(tester, find.text('Start again'));
      expect(find.text('0/3 played'), findsOneWidget);
      await press(tester, key('game-menu'));
      await press(tester, find.text('Main menu'));
      expect(game.gameMode, GameMode.mainMenu);
      expect(game.session.run, isNull);
    },
  );

  testWidgets('a paused toss leaves the checkpoint alone until a fresh tap', (
    tester,
  ) async {
    final session = DungeonSession(deal: firstRoom);
    final prefs = await SharedPreferences.getInstance();
    await boot(tester, session);
    await press(tester, find.text('Start New Run'));
    await session.saved;
    final original = prefs.getString(DungeonSession.storageKey);
    await tester.tap(key('flee'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await press(tester, key('game-menu'));
    expect(find.text('Game Menu'), findsOneWidget);
    expect(session.moves, isEmpty);
    expect(prefs.getString(DungeonSession.storageKey), original);
    await press(tester, find.text('Resume'));
    await tester.tap(key('flee'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    expect(session.moves, isEmpty);
    expect(prefs.getString(DungeonSession.storageKey), original);
    await tester.pump(const Duration(milliseconds: 100));
    await session.saved;
    final saved = RunCheckpoint.decode(
      prefs.getString(DungeonSession.storageKey)!,
    )!;
    expect(saved.position.flees, 1);
    expect(saved.moves, hasLength(1));
    expect(saved.position.cards.first, card('Orc'));
    await settle(tester);
    await settle(tester);
    expect(key('flee'), findsNothing);
  });

  testWidgets(
    'interrupting a flick preserves the room and a retry saves only one flee',
    (tester) async {
      final session = DungeonSession(deal: firstRoom);
      final prefs = await SharedPreferences.getInstance();
      await boot(tester, session);
      await press(tester, find.text('Start New Run'));
      await session.saved;
      final original = prefs.getString(DungeonSession.storageKey);

      Future<void> flick() async {
        final gesture = await tester.startGesture(
          tester.getCenter(key('flee')),
        );
        await gesture.moveBy(
          const Offset(85, -94),
          timeStamp: const Duration(milliseconds: 80),
        );
        await tester.pump();
        await gesture.up(timeStamp: const Duration(milliseconds: 84));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 105));
        expect(session.moves, isEmpty);
        expect(prefs.getString(DungeonSession.storageKey), original);
      }

      await flick();
      await press(tester, key('game-menu'));
      expect(session.moves, isEmpty);
      expect(prefs.getString(DungeonSession.storageKey), original);
      await press(tester, find.text('Resume'));
      await flick();
      await settle(tester);
      await session.saved;
      final saved = RunCheckpoint.decode(
        prefs.getString(DungeonSession.storageKey)!,
      )!;
      expect(saved.moves, hasLength(1));
      expect(saved.position.flees, 1);
      expect(saved.position.cards.first, card('Orc'));
      await settle(tester);
      expect(key('flee'), findsNothing);
    },
  );

  testWidgets('Start New Run immediately replaces an unfinished save', (
    tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final original = RunCheckpoint(firstRoom()).encode();
    await prefs.setString(DungeonSession.storageKey, original);
    final session = DungeonSession(deal: winningDeal);
    await boot(tester, session);
    expect(session.canContinue, isTrue);
    expect(session.run!.cards.first, card('Ogre'));
    expect(find.text('Room 1 · 20 HP'), findsNothing);
    expect(prefs.getString(DungeonSession.storageKey), original);

    await press(tester, find.text('Start New Run'));
    expect(find.byType(Modal), findsNothing);
    expect(find.byType(DungeonBoard), findsOneWidget);
    expect(session.run!.cards.first, card('Dagger'));
    await session.saved;
    expect(
      prefs.getString(DungeonSession.storageKey),
      RunCheckpoint(winningDeal()).encode(),
    );
  });

  testWidgets('start, play, quit, cold resume and restart in one tap', (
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
    expectCarvedPanel('How to play');
    await press(tester, find.text('Close'));
    await press(tester, find.text('Quit to Menu'));
    expect(find.bySemanticsLabel('Continue'), findsOneWidget);
    expect(find.text('Room 1 · 18 HP'), findsNothing);
    expect(session.run!.played, 2);
    await tester.pumpWidget(const SizedBox.shrink());
    await session.saved;
    session.dispose();
    SharedPreferences.resetStatic();
    final resumed = DungeonSession(deal: winningDeal);
    final reopened = await boot(tester, resumed);
    expect(reopened.gameMode, GameMode.mainMenu);
    expect(find.bySemanticsLabel('Continue'), findsOneWidget);
    await press(tester, find.text('Continue'));
    expect(find.text('2/3 played'), findsOneWidget);
    expect(resumed.run!.hp, 18);
    expect(resumed.run!.lastKill, card('Ogre'));
    await drop(tester, 'weapon', 'third');
    expect(resumed.run!.cards.first, card('Apple'));
    expect(resumed.run!.number, 2);
    await press(tester, key('game-menu'));
    await press(tester, find.text('Restart Run'));
    expect(find.byType(Modal), findsNothing);
    expect(resumed.moves, isEmpty);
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
      await drop(tester, 'fourth', 'bottom');
      expect(find.text('20/20 HP'), findsOneWidget);
      expect(find.bySemanticsLabel('Bread, health, power 4'), findsOneWidget);
      await drop(tester, 'weapon', 'second');
      expect(find.text('19/20 HP'), findsOneWidget);
      await drop(tester, 'third', 'bottom');
      await drop(tester, 'weapon', 'first');
      expectCarvedPanel('Practice complete');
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
        await drop(tester, 'first', 'bottom');
        await drop(tester, 'second', 'bottom');
        expectCarvedPanel('Defeat');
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
      expectCarvedPanel('Replace unreadable save?');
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
    expect(find.byType(Dialog), findsNothing);
    expect(key('inspected-card'), findsOneWidget);
    await keyPress(LogicalKeyboardKey.escape);
    expect(key('inspected-card'), findsNothing);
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
    await drop(tester, 'first', 'bottom');
    expect(session.run!.hp, 6);
    store.available = true;
    await press(tester, find.textContaining('Tap to retry'));
    final saved = RunCheckpoint.decode(store.value!);
    expect(saved!.position.hp, 6);
    expect(session.saveFailed, isFalse);
    store.available = false;
    await drop(tester, 'second', 'bottom');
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
    expectCarvedPanel('Local storage unavailable');
    await press(tester, find.text('Start new run'));
    await drop(tester, 'second', 'first');
    await press(tester, key('game-menu'));
    await press(tester, find.text('Quit to Menu'));
    expect(find.bySemanticsLabel('Continue, Unsaved'), findsOneWidget);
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
