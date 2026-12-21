import 'dart:async';

import 'package:mostly_fatal/settings/board_floor.dart';
import 'package:mostly_fatal/game/dungeon/card_sounds.dart';
import 'package:mostly_fatal/ui/stone.dart';
import 'package:mostly_fatal/ui/stone_slider.dart';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:mostly_fatal/menus/launch_message.dart';
import 'package:flame/flame.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flame/game.dart';
import 'package:mostly_fatal/game.dart';
import 'package:mostly_fatal/menus/menu_overlay.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Flame.device.fullScreen();

  final (_, _, _, sliderStone) = await (
    loadBoardFloor(),
    loadReadingSpeed(),
    stone.load(),
    loadSliderStone(),
  ).wait;
  final game = ShellGame();
  final menuReady = Completer<void>();
  final launchComplete = Completer<void>();

  runApp(
    MaterialApp(
      title: 'Mostly Fatal',
      theme: ThemeData(sliderTheme: stoneSliderTheme(sliderStone)),
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        if (child == null) {
          return const SizedBox.shrink();
        }
        return MediaQuery.withNoTextScaling(child: child);
      },
      home: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            GameWidget(game: game),
            MenuOverlay(
              game: game,
              cardSounds: CardSounds(),
              onReady: () => menuReady.complete(),
              launchComplete: kIsWeb ? null : launchComplete.future,
            ),
            if (!kIsWeb)
              LaunchMessage(
                onFinished: () => launchComplete.complete(),
                ready: Future.wait([game.loaded, menuReady.future])
                    .then((_) {}),
              ),
          ],
        ),
      ),
    ),
  );
}
