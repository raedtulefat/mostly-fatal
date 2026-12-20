import 'deck.dart';
import 'run.dart';

/// The bottom is a single drop destination. The equipped card is a source
/// inside it. Even directly over that card, a monster drop is barehanded.
enum Spot {
  first,
  second,
  third,
  fourth,
  weapon,
  bottom;

  bool get inRoom => index < DungeonRun.roomSize;

  DungeonCard? card(DungeonRun run) {
    if (this == weapon) return run.weapon;
    return index < run.slots.length ? run.slots[index] : null;
  }

  Move? dropOn(Spot destination, DungeonRun run) {
    if (destination == this) return null;
    final source = card(run);
    if (source == null) return null;
    if (destination == bottom && inRoom) {
      return switch (source.kind) {
        Encounter.monster => Move.barehanded(source),
        Encounter.health => Move.heal(source),
        Encounter.weapon => Move.equip(source),
      };
    }
    final target = destination.card(run);
    if (source.kind == Encounter.weapon && target?.kind == Encounter.monster) {
      return inRoom ? Move.combo(source, target!) : Move.attack(target!);
    }
    return null;
  }

  Iterable<Move> choices(DungeonRun run) sync* {
    for (final destination in values) {
      final move = dropOn(destination, run);
      if (move != null) yield move;
    }
  }

  String hint(DungeonRun run) {
    final source = card(run)!;
    return switch (source.kind) {
      Encounter.monster =>
        'Drag down to fight barehanded for ${source.power} damage.',
      Encounter.weapon when this == weapon =>
        choices(run).any((m) => run.blocked(m) == null)
            ? 'Drag onto a lit monster to attack.'
            : 'No monster here can be fought with this weapon.',
      Encounter.weapon when run.movesLeft < 2 =>
        'One move left. Drag down to equip.',
      Encounter.weapon =>
        run.cards.any((card) => card.kind == Encounter.monster)
            ? 'Drag down to equip or onto a monster to attack.'
            : 'Drag down to equip.',
      Encounter.health =>
        run.healUsed
            ? 'Healing used. Drag down to discard.'
            : 'Drag down to use this item.',
    };
  }
}

String weaponLimit(DungeonRun run) {
  if (run.weapon == null) return 'Unequipped';
  final last = run.lastKill;
  if (last == null) return 'Any power';
  if (last.power == 2) return 'Spent';
  return 'Up to ${last.power - 1}';
}

String reason(Blocked blocked, DungeonRun run) => switch (blocked) {
  Blocked.finished => 'This run is over.',
  Blocked.finalRoom => 'You must face the last room.',
  Blocked.alreadyPlayed => 'You can only flee before your first move.',
  Blocked.fledLastRoom => 'You fled the last room. Clear this one first.',
  Blocked.missingCard => 'That card has already been played.',
  Blocked.wrongType => 'Choose a matching target.',
  Blocked.noWeapon => 'Equip a weapon first.',
  Blocked.tooStrong =>
    run.lastKill!.power == 2
        ? 'This weapon is spent. Equip another or fight barehanded.'
        : 'This weapon can only fight monsters below power ${run.lastKill!.power}.',
  Blocked.needTwoMoves => 'You need two moves to equip and attack.',
};

String preview(DungeonRun run, Move move) {
  final blocked = run.blocked(move);
  if (blocked != null) return reason(blocked, run);
  final delta = run.hpChange(move);
  final cost = move.cost == 2 ? '2 moves' : '1 move';
  final name = move.target?.name;
  if (move.isFight) {
    final danger = run.hp + delta <= 0;
    final damage = danger ? '${-delta} damage · Fatal' : '${-delta} damage';
    final prefix = move.kind == MoveKind.barehanded
        ? 'Bare hands'
        : move.newWeapon != null && run.weapon != null
        ? 'Replace ${run.weapon!.name} · $name'
        : name;
    return '$prefix · $damage · $cost';
  }
  if (move.kind == MoveKind.equip) {
    final old = run.weapon;
    return old == null
        ? 'Equip $name · $cost'
        : 'Replace ${old.name} with $name · $cost';
  }
  if (move.kind == MoveKind.heal) {
    if (run.healUsed) return 'Discard $name · No healing · $cost';
    if (run.isFinalRoom &&
        run.movesLeft == 1 &&
        run.hp + delta == DungeonRun.maxHp) {
      return '$name · +$delta HP · +${move.target!.power} bonus points';
    }
    if (delta == 0) return 'Full health · Uses this room’s heal · $cost';
    return '$name · +$delta HP · $cost';
  }
  return 'Send all four cards to the bottom of the deck.';
}

String moveReport(DungeonRun before, Move move, DungeonRun after) {
  final next = after.number != before.number;
  final name = move.target?.name;
  final delta = before.hpChange(move);
  final result = switch (move.kind) {
    MoveKind.flee => 'You fled. You must face this room.',
    MoveKind.heal when before.healUsed =>
      '$name discarded. Healing already used.',
    MoveKind.heal when delta == 0 => 'Full health. $name used.',
    MoveKind.heal => '$name restored $delta HP.',
    MoveKind.equip => '$name equipped.',
    MoveKind.barehanded => '$name · ${-delta} damage barehanded.',
    MoveKind.attack ||
    MoveKind.equipAndAttack => '$name defeated · ${-delta} damage.',
  };
  if (after.isFinalRoom && next)
    return 'Last room. Resolve both cards. Healing is ready.';
  if (next) return '$result ${after.cards.first.name} carried over.';
  return result;
}
