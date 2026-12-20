import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show StandardMessageCodec;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mostly_fatal/game/dungeon/board_widgets.dart';
import 'package:mostly_fatal/game/dungeon/deck.dart';
import 'package:mostly_fatal/game/dungeon/run.dart';

DungeonCard card(String name) =>
    DungeonCard.deck.singleWhere((c) => c.name == name);

List<DungeonCard> withOpening(List<String> names) {
  final opening = names.map(card).toList();
  return [...opening, ...DungeonCard.deck.where((c) => !opening.contains(c))];
}

List<DungeonCard> firstRoom() => withOpening([
  'Ogre',
  'Longsword',
  'Skeleton',
  'Apple',
  'Orc',
  'Bread',
  'Hydra',
]);

// Resolving the first visible card each time wins. Each group of three is
// followed by the next group's first card, which carries into that room.
List<DungeonCard> winningDeal() => [
  'Dagger',
  'Short Sword',
  'War Axe',
  'Morning Star',
  'Longsword',
  'Warhammer',
  'Battle Axe',
  'Dragon Slayer',
  'Ancient Dragon',
  'Health Potion',
  'Hydra',
  'Chimera',
  'Healing Herbs',
  'Minotaur',
  'Cyclops',
  'Apple',
  'Cave Troll',
  'Ogre',
  'Orc',
  'Mummy',
  'Kobold Warrior',
  'Goblin',
  'Giant Bat',
  'Rat',
  'Greatsword',
  'Demon Lord',
  'Lich King',
  'Ambrosia',
  'Death Knight',
  'Vampire Lord',
  'Roasted Drumstick',
  'Necromancer',
  'Wraith',
  'Elixir of Life',
  'Gargoyle',
  'Ghoul',
  'Imp',
  'Zombie',
  'Skeleton',
  'Bread',
  'Slime',
  'Cheese',
  'Spider',
  'Dragon Heart',
].map(card).toList();

Move nextMove(DungeonRun s) {
  final c = s.cards.first;
  return switch (c.kind) {
    Encounter.monster => Move.attack(c),
    Encounter.weapon => Move.equip(c),
    Encounter.health => Move.heal(c),
  };
}

/// The production deal waits for its faces to decode. Let the engine do
/// that work in real time before driving the animation with a fake clock.
Future<void> loadTableArt(
  WidgetTester tester,
  List<DungeonCard> Function() deal, {
  bool includePractice = false,
}) async {
  if (kIsWeb) {
    // The Chrome widget runner supplies no asset bundle. Give its image
    // decoders a real, tiny PNG so the production loading gate still runs.
    // Native widget tests and packaged browser builds use the full artwork.
    // A decoder scheduled by a previous simulated clock cannot finish
    // inside the next test's zone.
    tester.binding.imageCache
      ..clear()
      ..clearLiveImages();
    final png = await tester.runAsync(() async {
      final image = await createTestImage(width: 8, height: 12);
      final bytes = await image.toByteData(format: ImageByteFormat.png);
      image.dispose();
      return bytes!;
    });
    final empty = const StandardMessageCodec().encodeMessage({})!;
    final manifest = utf8.encode(
      jsonEncode(base64.encode(Uint8List.sublistView(empty))),
    );
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      (key) async {
        final name = utf8.decode(Uint8List.sublistView(key!));
        if (name == 'AssetManifest.bin.json')
          return ByteData.sublistView(manifest);
        if (name.endsWith('.png') || name.endsWith('.webp')) return png;
        return null;
      },
    );
  }
  await tester.pumpWidget(const SizedBox());
  final context = tester.element(find.byType(SizedBox));
  await tester.runAsync(
    () => Future.wait([
      warmRoom(context, DungeonRun.start(deal())),
      if (includePractice && deal != firstRoom)
        warmRoom(context, DungeonRun.start(firstRoom())),
    ]),
  );
  await tester.pump();
}
