import 'deck.dart';
import 'run.dart';

/// The four room positions and three permanent drop targets. A slot stays
/// where it was dealt even if the neighbouring card has been resolved.
enum Spot {
  first,
  second,
  third,
  fourth,
  hands,
  weapon,
  health;

  bool get inRoom => index < DungeonRun.roomSize;
  DungeonCard? card(DungeonRun run) {
    if (this == weapon) return run.weapon;
    return index < run.slots.length ? run.slots[index] : null;
  }

  Move? dropOn(Spot destination, DungeonRun run) {
    if (destination == this) return null;
    final source = card(run);
    if (source == null) return null;
    final target = destination.card(run);
    switch (source.kind) {
      case Encounter.monster:
        if (destination == hands) return Move.barehanded(source);
        if (destination == weapon) return Move.attack(source);
      case Encounter.health:
        if (destination == health) return Move.heal(source);
      case Encounter.weapon:
        if (destination == weapon && inRoom) return Move.equip(source);
        if (target != null && target.kind == Encounter.monster) {
          return inRoom ? Move.combo(source, target) : Move.attack(target);
        }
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
    final source = card(run);
    if (this == weapon && source == null)
      return 'Drag a weapon here to equip it.';
    if (this == hands) return 'Drag a monster here to fight barehanded.';
    if (this == health) return 'Drag a health item here to use it.';
    return switch (source!.kind) {
      Encounter.monster =>
        run.weapon == null
            ? 'Drag to Bare hands, or equip a weapon first.'
            : run.blocked(Move.attack(source)) != null
            ? 'Too strong for this weapon. Drag to Bare hands for full damage.'
            : 'Drag to Bare hands or your equipped weapon.',
      Encounter.weapon when this == weapon =>
        choices(run).any((m) => run.blocked(m) == null)
            ? 'Drag to a lit monster to attack.'
            : 'No monster here can be fought with this weapon.',
      Encounter.weapon when run.movesLeft < 2 =>
        'One move left. Drag to Weapon to equip.',
      Encounter.weapon =>
        run.cards.any((card) => card.kind == Encounter.monster)
            ? 'Drag to Weapon to equip or to a monster for two moves.'
            : 'Drag to Weapon to equip for one move.',
      Encounter.health =>
        run.healUsed
            ? 'Healing used. Drag to Health to discard for one move.'
            : 'Drag to Health to use this item.',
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
    final replacing = move.newWeapon != null && run.weapon != null
        ? 'Replace ${run.weapon!.name} · '
        : '';
    return '$replacing$name · $damage · $cost';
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
