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
