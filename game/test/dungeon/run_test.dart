import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mostly_fatal/game/dungeon/deck.dart';
import 'package:mostly_fatal/game/dungeon/run.dart';
import 'package:mostly_fatal/game/dungeon/session.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

void main() {
  final sword = card('Longsword'),
      ogre = card('Ogre'),
      skeleton = card('Skeleton');
  final apple = card('Apple'), bread = card('Bread');
  final combo = Move.combo(sword, ogre);

  test('the locked gallery is one finite 44-card deck', () {
    final deck = DungeonCard.deck;
    expect(deck, hasLength(44));
    expect(DungeonCard.byAsset, hasLength(44));
    for (final kind in Encounter.values) {
      final powers = deck.where((c) => c.kind == kind).map((c) => c.power);
      final monster = kind == Encounter.monster;
      expect(powers, [
        for (int p = 2; p <= (monster ? 14 : 10); p++) ...[p, if (monster) p],
      ]);
    }
    expect(() => DungeonRun.start(deck.skip(1)), throwsArgumentError);
    expect(
      () => DungeonRun.start([deck.last, ...deck.skip(1)]),
      throwsArgumentError,
    );
    expect(() => deck.removeLast(), throwsUnsupportedError);
  });

  test('equip and attack is atomic and matches two single moves', () {
    final start = DungeonRun.start(firstRoom());
    final run = start.play(combo);
    final separate = start.play(Move.equip(sword)).play(Move.attack(ogre));
    expect(start.cards, hasLength(4));
    expect(start.draw, hasLength(40));
    expect(start.hp, 20);
    expect(start.weapon, isNull);
    expect(start.score, isNull);
    expect(run.slots, [null, null, skeleton, apple]);
    expect(run.slots, separate.slots);
    expect(run.weapon, sword);
    expect(run.lastKill, ogre);
    expect(run.hp, 18);
    expect(run.movesLeft, 1);
    expect(run.play(combo), same(run));
    final next = run.play(Move.heal(apple));
    expect(next.cards.map((c) => c.name), [
      'Skeleton',
      'Orc',
      'Bread',
      'Hydra',
    ]);
    expect(next.draw, hasLength(37));
    expect(next.weapon, sword);
    expect(next.lastKill, ogre);
    expect(next.healUsed, isFalse);
    expect(next.number, 2);
    expect(next.hp, 20);
    expect(next.played, 0);
    final orc = card('Orc');
    final correct = next
        .play(Move.attack(orc))
        .play(Move.attack(skeleton))
        .play(Move.heal(bread));
    expect(correct.hp, 20);
    expect(correct.cards.first, card('Hydra'));
    final reverse = next.play(Move.attack(skeleton));
    expect(reverse.blocked(Move.attack(orc)), Blocked.tooStrong);
    expect(reverse.play(Move.barehanded(orc)).play(Move.heal(bread)).hp, 17);
    final armed = run.play(Move.attack(skeleton));
    expect(armed.hp, 18);
    expect(armed.lastKill, skeleton);
    expect(armed.cards.first, apple);
    final bare = run.play(Move.barehanded(skeleton));
    expect(bare.hp, 14);
    expect(bare.lastKill, ogre);
    expect(bare.weapon, sword);
  });

  test(
    'ineligible, stale, wrong-type and over-budget actions never mutate',
    () {
      final root = DungeonRun.start(firstRoom());
      for (final invalid in [
        Move.heal(sword),
        Move.attack(ogre),
        Move.equip(ogre),
        Move.combo(ogre, skeleton),
        Move.combo(sword, apple),
        Move.heal(bread),
        Move.barehanded(apple),
        Move.combo(card('Dagger'), ogre),
      ]) {
        expect(root.play(invalid), same(root));
      }
      final one = root.play(Move.heal(apple)).play(Move.barehanded(skeleton));
      expect(one.blocked(combo), Blocked.needTwoMoves);
      expect(one.play(combo), same(one));
      expect(one.weapon, isNull);
      expect(one.play(Move.equip(sword)).cards.first, ogre);
      final checkpoint = RunCheckpoint(firstRoom());
      final before = checkpoint.position;
      expect(checkpoint.apply(before, combo), isTrue);
      expect(checkpoint.apply(before, Move.heal(apple)), isFalse);
      expect(checkpoint.moves, hasLength(1));
    },
  );

  test('no ties, a new weaker weapon works, bare hands keep the limit', () {
    final gargoyle = card('Gargoyle'), dagger = card('Dagger');
    final start = DungeonRun.start(
      withOpening([
        'Longsword',
        'Ogre',
        'Gargoyle',
        'Dagger',
        'Spider',
        'Rat',
        'Hydra',
      ]),
    );
    final hit = start.play(combo);
    expect(hit.blocked(Move.attack(gargoyle)), Blocked.tooStrong);
    expect(hit.play(Move.attack(gargoyle)), same(hit));
    final reset = hit.play(Move.equip(dagger));
    expect(reset.lastKill, isNull);
    expect(reset.weapon, dagger);
    expect(reset.play(Move.attack(gargoyle)).hp, 12);
    final rat = reset.play(Move.attack(card('Rat')));
    expect(rat.hp, 18);
    expect(rat.blocked(Move.attack(card('Spider'))), Blocked.tooStrong);
    final fresh = hit.play(Move.barehanded(gargoyle));
    expect(fresh.play(Move.combo(dagger, card('Hydra'))).hp, -1);
  });

  test('the first heart uses the room allowance even at full HP', () {
    final run = DungeonRun.start(
      withOpening(['Apple', 'Ogre', 'Bread', 'Cheese']),
    );
    final spent = run.play(Move.heal(apple)).play(Move.barehanded(ogre));
    expect(spent.healUsed, isTrue);
    expect(spent.hpChange(Move.heal(bread)), 0);
    final carry = spent.play(Move.heal(bread));
    expect(carry.hp, 12);
    expect(carry.play(Move.heal(card('Cheese'))).hp, 15);
    final capped = DungeonRun.start(withOpening(['Rat', 'Bread']))
        .play(Move.barehanded(card('Rat')))
        .play(Move.heal(bread));
    expect(capped.hp, 20);
  });

  test('flee preserves return order, equipment and the last kill', () {
    const flee = Move.flee();
    var run = DungeonRun.start(firstRoom()).play(combo);
    expect(run.blocked(flee), Blocked.alreadyPlayed);
    run = run.play(Move.heal(apple));
    final skipped = run.play(flee);
    expect(skipped.flees, 1);
    expect(skipped.number, 2);
    expect(skipped.resolved, 3);
    expect(skipped.draw.length, 37);
    expect(skipped.cards, run.draw.take(4));
    expect(skipped.draw.skip(33), run.cards);
    expect(skipped.weapon, sword);
    expect(skipped.lastKill, ogre);
    expect(skipped.blocked(flee), Blocked.fledLastRoom);
    expect(skipped.play(flee), same(skipped));
    var cleared = skipped;
    for (final c in skipped.cards.take(3)) {
      cleared = cleared.play(Move.barehanded(c));
    }
    expect(cleared.blocked(flee), isNull);
  });

  test('one card left to draw still permits a full-room flee', () {
    var run = DungeonRun.start(winningDeal());
    while (run.resolved < 39) {
      run = run.play(nextMove(run));
    }
    final last = run.draw.single;
    final after = run.play(const Move.flee());
    expect(after.cards, [last, ...run.cards.take(3)]);
    expect(after.draw.single, run.cards.last);
    expect(after.resolved, 39);
  });

  test('loss counts only unresolved monsters and keeps overkill', () {
    final run = DungeonRun.start(withOpening(['Ancient Dragon', 'Ogre']))
        .play(Move.barehanded(card('Ancient Dragon')))
        .play(Move.barehanded(ogre));
    expect(run.outcome, Outcome.defeat);
    expect(run.hp, -2);
    expect(run.monsterPenalty, 208 - 14 - 8);
    expect(run.score, -188);
    expect(run.lastCard, ogre);
    expect(run.play(const Move.flee()), same(run));
    expect(run.play(Move.barehanded(run.cards.first)), same(run));
  });

  test(
    'fourteen rooms then exactly two cards, fresh healing, both victories',
    () {
      var state = DungeonRun.start(winningDeal());
      for (var i = 0; i < 42; i++) {
        expect(state.resolved, i);
        expect(state.blocked(nextMove(state)), isNull);
        state = state.play(nextMove(state));
      }
      expect(state.isFinalRoom, isTrue);
      expect(state.cards, hasLength(2));
      expect(state.draw, isEmpty);
      expect(state.limit, 2);
      expect(state.number, 15);
      expect(state.finished, isFalse);
      expect(state.blocked(const Move.flee()), Blocked.finalRoom);
      final lastHeal = Move.heal(card('Dragon Heart'));
      final lastHit = Move.attack(card('Spider'));
      final partly = state.play(lastHit);
      expect(partly.finished, isFalse);
      expect(partly.movesLeft, 1);
      final best = partly.play(lastHeal);
      expect(best.outcome, Outcome.bonusVictory);
      expect(best.score, 30);
      expect(best.resolved, 44);
      expect(best.cleared, 15);
      expect(best.play(lastHit), same(best));
      final normal = state.play(lastHeal).play(lastHit);
      expect(normal.outcome, Outcome.victory);
      expect(normal.score, 20);
      final deck = winningDeal();
      deck[41] = card('Spider');
      deck[42] = card('Cheese');
      state = DungeonRun.start(deck);
      for (var i = 0; i < 44; i++) {
        state = state.play(nextMove(state));
      }
      expect(state.outcome, Outcome.victory);
      expect(state.score, 20);
    },
  );

  test('zero HP on card 44 is a defeat even with zero monsters left', () {
    final deal = winningDeal();
    deal.replaceRange(
      36,
      44,
      [
        'Dragon Heart',
        'Cheese',
        'Bread',
        'Imp',
        'Zombie',
        'Skeleton',
        'Slime',
        'Spider',
      ].map(card),
    );
    var run = DungeonRun.start(deal);
    for (var i = 0; i < 39; i++) {
      run = run.play(nextMove(run));
    }
    expect(run.hp, 20);
    while (run.resolved < 43) {
      run = run.play(Move.barehanded(run.cards.first));
      expect(run.finished, isFalse);
    }
    expect(run.hp, 2);
    expect(run.cards.single, card('Spider'));
    run = run.play(Move.barehanded(run.cards.single));
    expect(run.resolved, 44);
    expect(run.hp, 0);
    expect(run.score, 0);
    expect(run.cleared, 14);
    expect(run.outcome, Outcome.defeat);
  });

  test(
    'the final pair allows a combo, and a capped heal uses its full bonus',
    () {
      final deal = winningDeal();
      final alternate = [...deal];
      alternate[0] = deal.last;
      alternate[43] = deal.first;
      for (final order in [deal, alternate]) {
        var run = DungeonRun.start(order);
        for (var i = 0; i < 42; i++) {
          run = run.play(nextMove(run));
        }
        expect(run.movesLeft, 2);
        final spider = card('Spider');
        if (order.last.kind == Encounter.weapon) {
          final win = run.play(Move.combo(card('Dagger'), spider));
          expect(win.outcome, Outcome.victory);
          expect(win.resolved, 44);
          expect(win.hp, 20);
        } else {
          final hurt = run.play(Move.barehanded(spider));
          expect(hurt.hp, 18);
          final healed = hurt.play(Move.heal(order.last));
          expect(healed.hp, 20);
          expect(healed.score, 30);
        }
      }
    },
  );

  test(
    'legal moves terminate and conserve cards across 1,000 shuffled runs',
    () {
      for (var seed = 0; seed < 1000; seed++) {
        final rng = Random(seed);
        final deck = [...DungeonCard.deck]..shuffle(rng);
        var run = DungeonRun.start(deck);
        final used = <DungeonCard>{};
        var steps = 0;
        while (!run.finished) {
          expect(++steps, lessThanOrEqualTo(58));
          final options = <Move>[const Move.flee()];
          for (final c in run.cards) {
            options.addAll([
              Move.equip(c),
              Move.heal(c),
              Move.attack(c),
              Move.barehanded(c),
            ]);
            for (final t in run.cards) {
              options.add(Move.combo(c, t));
            }
          }
          options.removeWhere((m) => run.blocked(m) != null);
          final chosen = options[rng.nextInt(options.length)];
          final next = run.play(chosen);
          expect(next.hp, run.hp + run.hpChange(chosen));
          if (chosen.target != null) expect(used.add(chosen.target!), isTrue);
          if (chosen.newWeapon != null)
            expect(used.add(chosen.newWeapon!), isTrue);
          expect(next.resolved, used.length);
          expect({...next.draw, ...next.cards, ...used}, hasLength(44));
          expect(next.hp, lessThanOrEqualTo(20));
          run = next;
        }
        expect(run.score, isNotNull);
      }
    },
  );

  test('invalid checkpoints cannot be resumed', () {
    for (final raw in [
      '{',
      'null',
      '{}',
      '{"order":[],"moves":[]}',
      '[0, 1]',
    ]) {
      expect(RunCheckpoint.decode(raw), isNull);
    }
    final run = RunCheckpoint(firstRoom());
    final saved = run.encode();
    expect(
      RunCheckpoint.decode(saved.replaceFirst('ogre.png', 'rat.png')),
      isNull,
    );
    expect(
      RunCheckpoint.decode(saved.replaceFirst('[]', '[["attack",null,null]]')),
      isNull,
    );
    expect(
      RunCheckpoint.decode(
        saved.replaceFirst('[]', '[["flee",null,null],["flee",null,null]]'),
      ),
      isNull,
    );
  });

  test(
    'save, cold resume, replace and finish clear only the live run',
    () async {
      SharedPreferences.setMockInitialValues({'other': 'kept'});
      final session = DungeonSession(deal: firstRoom)..start();
      expect(session.play(session.run!, combo), isTrue);
      expect(session.play(session.run!, Move.heal(apple)), isTrue);
      expect(session.play(session.run!, const Move.flee()), isTrue);
      await session.saved;
      SharedPreferences.resetStatic();
      final restored = DungeonSession(deal: winningDeal);
      await restored.load();
      expect(restored.canContinue, isTrue);
      expect(restored.run!.cards, session.run!.cards);
      expect(restored.run!.draw, session.run!.draw);
      expect(restored.run!.weapon, sword);
      expect(restored.run!.lastKill, ogre);
      expect(restored.run!.fledLastRoom, isTrue);
      restored.start();
      for (var i = 0; i < 44; i++) {
        expect(restored.play(restored.run!, nextMove(restored.run!)), isTrue);
      }
      await restored.saved;
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), {'other'});
      final again = DungeonSession();
      await again.load();
      expect(again.canContinue, isFalse);
    },
  );
  test(
    'a late save cannot overwrite a defeat or a subsequent replay',
    () async {
      final slow = _SlowStore();
      final session = DungeonSession(
        deal: () => withOpening(['Ancient Dragon', 'Ogre']),
        store: slow,
      )..start();
      await slow.firstWrite.future;
      session.play(session.run!, Move.barehanded(card('Ancient Dragon')));
      session.play(session.run!, Move.barehanded(ogre));
      expect(session.canContinue, isFalse);
      expect(slow.writes, hasLength(1));
      session.start();
      session.play(session.run!, const Move.flee());
      slow.allowWrites.complete();
      await session.saved;
      expect(slow.writes, hasLength(5));
      expect(slow.writes[2], isNull);
      final live = RunCheckpoint.decode(slow.writes.last!)!;
      expect(live.position.flees, 1);
      expect(live.position.hp, 20);
      expect(session.saveFailed, isFalse);
    },
  );
}

class _SlowStore implements LocalRunStore {
  final firstWrite = Completer<void>();
  final allowWrites = Completer<void>();
  final writes = <String?>[];
  @override
  Future<String?> read() async => null;
  @override
  Future<bool> write(String? data) async {
    writes.add(data);
    if (!firstWrite.isCompleted) {
      firstWrite.complete();
      await allowWrites.future;
      return false;
    }
    return true;
  }
}
