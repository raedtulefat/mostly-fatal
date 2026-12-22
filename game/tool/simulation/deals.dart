import 'package:mostly_fatal/game/dungeon/deck.dart';
import 'package:mostly_fatal/game/dungeon/run.dart';

typedef Json = Map<String, dynamic>;

const protocol = 'classic-pairs-v1';
const shuffleVersion = 'fisher-yates-mulberry32-v1';
const maxSeed = 0xffffffff;
const maxDeals = 10000;

void require(bool condition, String message) {
  if (!condition) throw StateError(message);
}

// Slot identity is independent of the display name, frame and artwork. Each
// physical copy gets a permanent index. Power edits never re-sort the deck.
final List<String> slots = [
  for (int power = 2; power <= 14; power++)
    for (final copy in ['a', 'b']) 'M${power.toString().padLeft(2, '0')}$copy',
  for (final kind in ['W', 'H'])
    for (int power = 2; power <= 10; power++)
      '$kind${power.toString().padLeft(2, '0')}',
];

final Map<DungeonCard, int> _indices = DungeonCard.deck.asMap().map(
  (i, c) => MapEntry(c, i),
);

int indexOf(DungeonCard card) => _indices[card]!;
String? slotOf(DungeonCard? card) => card == null ? null : slots[indexOf(card)];

List<Json> mechanics() => [
  for (final c in DungeonCard.deck)
    {'slot': slotOf(c), 'kind': c.kind.name, 'power': c.power},
];

void validateDeck(List<dynamic> deck, {required bool classic}) {
  require(
    deck.length == slots.length,
    'Different card count. Define a new pairing protocol.',
  );
  for (var i = 0; i < slots.length; i++) {
    final id = slots[i];
    final kind = switch (id[0]) {
      'M' => 'monster',
      'W' => 'weapon',
      _ => 'health',
    };
    final card = deck[i];
    require(
      card['slot'] == id && card['kind'] == kind,
      'Incompatible slot $id. Define a new pairing protocol.',
    );
    final power = card['power'];
    require(power is int && power > 0, 'Invalid power at $id.');
    require(
      !classic || power == int.parse(id.substring(1, 3)),
      'Classic power changed at $id. Name the candidate and document the change.',
    );
  }
}

// Versioned, platform-independent on the native Dart VM. Deal, control and
// paired bootstrap streams never share mutable state.
class Stream32 {
  Stream32(this._state);
  int _state;

  int _next() {
    _state = (_state + 0x6d2b79f5) & maxSeed;
    var z = _state;
    z = ((z ^ (z >> 15)) * (z | 1)) & maxSeed;
    z = (z ^ (z + ((z ^ (z >> 7)) * (z | 61)))) & maxSeed;
    return z ^ (z >> 14);
  }

  int pick(int count) {
    if (count <= 0 || count > maxSeed) throw RangeError.value(count);
    final ceiling = (0x100000000 ~/ count) * count;
    int value;
    do {
      value = _next();
    } while (value >= ceiling);
    return value % count;
  }
}

void validateSeeds(List<int> seeds) {
  require(
    seeds.isNotEmpty && seeds.length <= maxDeals,
    'Expected 1–$maxDeals deals.',
  );
  require(
    seeds.every((s) => s > 0 && s <= maxSeed),
    'Seeds must be positive 32-bit integers.',
  );
  require(seeds.toSet().length == seeds.length, 'Duplicate deal seed.');
}

List<int> shuffled(int seed) {
  final rng = Stream32(seed);
  final order = List.generate(slots.length, (i) => i);
  for (var i = order.length - 1; i > 0; i--) {
    final j = rng.pick(i + 1);
    final tmp = order[i];
    order[i] = order[j];
    order[j] = tmp;
  }
  return order;
}

DungeonRun start(List<int> order) =>
    DungeonRun.start(order.map((index) => DungeonCard.deck[index]));

// A gesture fits in one byte. Encode occupied board positions, never assets.
// 0 = flee, 1–4 = take, 5–8 = attack, 9–24 = weapon × monster.
int encodeMove(DungeonRun run, Move move) {
  if (move.kind == MoveKind.flee) return 0;
  final i = run.slots.indexOf(move.target);
  if (move.newWeapon != null) {
    return 9 + 4 * run.slots.indexOf(move.newWeapon) + i;
  }
  return (move.kind == MoveKind.attack ? 5 : 1) + i;
}

Json describeMove(Move move) => {
  'move': move.kind.name,
  if (move.newWeapon != null) 'with': slotOf(move.newWeapon),
  if (move.target != null) 'target': slotOf(move.target),
};
