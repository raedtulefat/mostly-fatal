// The cut of the card, as a fraction of its width. The print, preview,
// paper edges and touch target all follow the same corners.
const cardCornerFraction = .065;

// Card Builder and the dungeon share one roster. Artwork paths are stable
// identities, including the two different monsters at each power.
bool isMonsterAsset(String? path) =>
    path?.startsWith('assets/cards/assets/monsters/') ?? false;

bool isWeaponAsset(String? path) =>
    path?.startsWith('assets/cards/assets/weapons/') ?? false;

bool isHealthAsset(String? path) =>
    path?.startsWith('assets/cards/assets/health/') ?? false;

const primaryBackground = 'assets/cards/backgrounds/primary.png';
const enemyBackground = 'assets/cards/backgrounds/enemy-default.png';
const weaponsBackground = 'assets/cards/backgrounds/weapons-default.png';
const healthBackground = 'assets/cards/backgrounds/health-default.png';
const monsterFrame = 'assets/cards/frames/monster.png';
const healthFrame = 'assets/cards/frames/health.png';
const weaponFrame = 'assets/cards/frames/weapon.png';
const _skull = 'assets/cards/overlays/skull.png';
const _crossedSwords = 'assets/cards/overlays/crossed_swords.png';
const heartFlagAsset = 'assets/cards/overlays/heart.png';
typedef CardTypeFlag = ({String asset, String label, String category});

// This order is also the gallery order. Primary has no trim or caption panel.
const defaultFrames = <String, String?>{
  primaryBackground: null,
  enemyBackground: monsterFrame,
  healthBackground: healthFrame,
  weaponsBackground: weaponFrame,
};

const frameFlags = <String, CardTypeFlag>{
  monsterFrame: (asset: _skull, label: 'Skull', category: 'Monster'),
  healthFrame: (asset: heartFlagAsset, label: 'Heart', category: 'Health'),
  weaponFrame: (
    asset: _crossedSwords,
    label: 'Crossed swords',
    category: 'Weapon',
  ),
};

String backgroundForAsset(String path) {
  if (isHealthAsset(path)) return healthBackground;
  if (isWeaponAsset(path)) return weaponsBackground;
  return enemyBackground;
}

class CardDetails {
  const CardDetails(
    this.title,
    this.flavour,
    this.icon,
    this.power, {
    this.framing,
  });
  final String title;
  final String flavour;
  final String icon;
  final int power;
  final ({double scale, double panY})? framing;
}

const monsterDetails = {
  'assets/cards/assets/monsters/rat.png': CardDetails(
    "Rat",
    "Technically, you're in his house.",
    _skull,
    2,
  ),
  'assets/cards/assets/monsters/spider.png': CardDetails(
    "Spider",
    "Has eight legs. Still refuses to walk away.",
    _skull,
    2,
  ),
  'assets/cards/assets/monsters/giant-bat.png': CardDetails(
    "Giant Bat",
    "Essentially a mouse with air superiority.",
    _skull,
    3,
  ),
  'assets/cards/assets/monsters/slime.png': CardDetails(
    "Slime",
    "Nobody is entirely sure which end bites.",
    _skull,
    3,
  ),
  'assets/cards/assets/monsters/goblin.png': CardDetails(
    "Goblin",
    "Picks his nose. Occasionally someone else's.",
    _skull,
    4,
  ),
  'assets/cards/assets/monsters/skeleton.png': CardDetails(
    "Skeleton",
    "Has considerably less to lose than you.",
    _skull,
    4,
  ),
  'assets/cards/assets/monsters/kobold-warrior.png': CardDetails(
    "Kobold Warrior",
    "His armour belonged to a considerably larger colleague.",
    _skull,
    5,
  ),
  'assets/cards/assets/monsters/zombie.png': CardDetails(
    "Zombie",
    "“Grrrnnngh… braaagh… mrrrph.”",
    _skull,
    5,
  ),
  'assets/cards/assets/monsters/mummy.png': CardDetails(
    "Mummy",
    "Di ebtadet teshokk en shakhabeet el-heetan di heyya elli betlemm el-naas!",
    _skull,
    6,
    framing: (scale: 0.92, panY: 54),
  ),
  'assets/cards/assets/monsters/imp.png': CardDetails(
    "Imp",
    "A minor inconvenience with major ambitions.",
    _skull,
    6,
  ),
  'assets/cards/assets/monsters/orc.png': CardDetails(
    "Orc",
    "Can count to ten, provided he puts the axe down.",
    _skull,
    7,
  ),
  'assets/cards/assets/monsters/ghoul.png': CardDetails(
    "Ghoul",
    "Finds funerals rather poorly catered.",
    _skull,
    7,
  ),
  'assets/cards/assets/monsters/ogre.png': CardDetails(
    "Ogre",
    "Whatever he lacks in intelligence, he also lacks in hygiene.",
    _skull,
    8,
  ),
  'assets/cards/assets/monsters/gargoyle.png': CardDetails(
    "Gargoyle",
    "Has strong opinions about pigeons.",
    _skull,
    8,
  ),
  'assets/cards/assets/monsters/cave-troll.png': CardDetails(
    "Cave Troll",
    "Has never seen daylight. Daylight is grateful.",
    _skull,
    9,
  ),
  'assets/cards/assets/monsters/wraith.png': CardDetails(
    "Wraith",
    "A lingering problem in every sense.",
    _skull,
    9,
  ),
  'assets/cards/assets/monsters/cyclops.png': CardDetails(
    "Cyclops",
    "Remarkably focused.",
    _skull,
    10,
  ),
  'assets/cards/assets/monsters/necromancer.png': CardDetails(
    "Necromancer",
    "Believes retirement is terribly inefficient.",
    _skull,
    10,
  ),
  'assets/cards/assets/monsters/minotaur.png': CardDetails(
    "Minotaur",
    "Knows the way out. Won't tell you.",
    _skull,
    11,
    framing: (scale: 0.93, panY: 24),
  ),
  'assets/cards/assets/monsters/vampire-lord.png': CardDetails(
    "Vampire Lord",
    "Hasn’t aged a day. His diet remains strictly human.",
    _skull,
    11,
  ),
  'assets/cards/assets/monsters/chimera.png': CardDetails(
    "Chimera",
    "Suffers from a split personality. Two of them deny it.",
    _skull,
    12,
  ),
  'assets/cards/assets/monsters/death-knight.png': CardDetails(
    "Death Knight",
    "Death did very little for his temperament.",
    _skull,
    12,
  ),
  'assets/cards/assets/monsters/hydra.png': CardDetails(
    "Hydra",
    "Beheading it is generally considered encouragement.",
    _skull,
    13,
  ),
  'assets/cards/assets/monsters/lich-king.png': CardDetails(
    "Lich King",
    "Has been dying to retire for centuries.",
    _skull,
    13,
  ),
  'assets/cards/assets/monsters/ancient-dragon.png': CardDetails(
    "Ancient Dragon",
    "Considers your entire civilisation a recent development.",
    _skull,
    14,
  ),
  'assets/cards/assets/monsters/demon-lord.png': CardDetails(
    "Demon Lord",
    "Your arrival was noted in the minutes.",
    _skull,
    14,
    framing: (scale: 1.05, panY: -76),
  ),
};

const weaponDetails = {
  'assets/cards/assets/weapons/dagger.png': CardDetails(
    "Dagger",
    "For disagreements of a more personal nature.",
    _crossedSwords,
    2,
  ),
  'assets/cards/assets/weapons/short-sword.png': CardDetails(
    "Short Sword",
    "A longsword, according to the receipt.",
    _crossedSwords,
    3,
  ),
  'assets/cards/assets/weapons/war-axe.png': CardDetails(
    "War Axe",
    "Originally intended for wood. Branched out.",
    _crossedSwords,
    4,
  ),
  'assets/cards/assets/weapons/morning-star.png': CardDetails(
    "Morning Star",
    "A dreadful thing to wake up to.",
    _crossedSwords,
    5,
  ),
  'assets/cards/assets/weapons/longsword.png': CardDetails(
    "Longsword",
    "For those who value their personal space.",
    _crossedSwords,
    6,
  ),
  'assets/cards/assets/weapons/warhammer.png': CardDetails(
    "Warhammer",
    "Opens most doors. Even those marked pull.",
    _crossedSwords,
    7,
  ),
  'assets/cards/assets/weapons/battle-axe.png': CardDetails(
    "Battle Axe",
    "Double-edged, for the indecisive.",
    _crossedSwords,
    8,
  ),
  'assets/cards/assets/weapons/greatsword.png': CardDetails(
    "Greatsword",
    "Requires both hands and most of the corridor.",
    _crossedSwords,
    9,
  ),
  'assets/cards/assets/weapons/dragon-slayer.png': CardDetails(
    "Dragon Slayer",
    "Named during a particularly optimistic afternoon.",
    _crossedSwords,
    10,
  ),
};

const healthDetails = {
  'assets/cards/assets/health/apple.png': CardDetails(
    'Apple',
    'Keeps the doctor away. Sadly, not the dragon.',
    heartFlagAsset,
    2,
  ),
  'assets/cards/assets/health/cheese.png': CardDetails(
    'Cheese',
    'Has matured considerably more than its owner.',
    heartFlagAsset,
    3,
  ),
  'assets/cards/assets/health/bread.png': CardDetails(
    'Bread',
    'Freshly baked at some point in history.',
    heartFlagAsset,
    4,
  ),
  'assets/cards/assets/health/healing_herbs.png': CardDetails(
    'Healing Herbs',
    'Medicinal, according to the man who sold them.',
    heartFlagAsset,
    5,
    framing: (scale: 0.85, panY: 34),
  ),
  'assets/cards/assets/health/roasted_drumstick.png': CardDetails(
    'Roasted Drumstick',
    'Best not to enquire about the bird.',
    heartFlagAsset,
    6,
    framing: (scale: 0.90, panY: 43),
  ),
  'assets/cards/assets/health/health_potion.png': CardDetails(
    'Health Potion',
    'Shake well. The instructions end rather abruptly here.',
    heartFlagAsset,
    7,
    framing: (scale: 0.91, panY: 0),
  ),
  'assets/cards/assets/health/elixir_of_life.png': CardDetails(
    'Elixir of Life',
    'Now available in a sugar-free formula. Still contains preservatives.',
    heartFlagAsset,
    8,
    framing: (scale: 0.88, panY: 0),
  ),
  'assets/cards/assets/health/ambrosia.png': CardDetails(
    'Ambrosia',
    'Food of the gods. Surprisingly high in cholesterol.',
    heartFlagAsset,
    9,
  ),
  'assets/cards/assets/health/dragon_heart.png': CardDetails(
    'Dragon Heart',
    'The previous owner is no longer using it.',
    heartFlagAsset,
    10,
    framing: (scale: 0.92, panY: 0),
  ),
};

const cardDetails = {...monsterDetails, ...weaponDetails, ...healthDetails};

enum Encounter { monster, weapon, health }

class DungeonCard {
  const DungeonCard._(this.kind, this.asset, this.details);
  final Encounter kind;
  final String asset;
  final CardDetails details;
  int get power => details.power;
  String get name => details.title;
  String get background => backgroundForAsset(asset);
  String get frame => defaultFrames[background]!;

  static final List<DungeonCard> deck = List.unmodifiable([
    for (final entry in monsterDetails.entries)
      DungeonCard._(Encounter.monster, entry.key, entry.value),
    for (final entry in weaponDetails.entries)
      DungeonCard._(Encounter.weapon, entry.key, entry.value),
    for (final entry in healthDetails.entries)
      DungeonCard._(Encounter.health, entry.key, entry.value),
  ]);
  static final Map<String, DungeonCard> byAsset = Map.unmodifiable({
    for (final card in deck) card.asset: card,
  });

  @override
  String toString() => name;
}
