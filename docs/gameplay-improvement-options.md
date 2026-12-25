# Gameplay improvement options

22 December 2026 · **Five ideas for discussion.** None has been approved, implemented or tested. The [Classic rules](gameplay-rulebook.md) and [original results](simulation/baseline/result.md) remain the reference.

**Goal.** Give players more reasons to reconsider their next move. The [Classic review](simulation/findings.md#room-variety-and-weapon-limits) found multiple ways to survive 81.82% of full rooms the simulated planner visited. A playtest can tell us which of those choices actually feel interesting.

## 1. Tactical fleeing

**Recommended first experiment.** The planner [fled when allowed](simulation/findings.md#frequent-retreats) 70.27% of the time. In 81.89% of runs it fled in at least three successive room numbers. A second use for the existing chip could change that rhythm while keeping the same deck and board.

Before playing a card, the player could stay or spend the Flee chip in one of two ways.

- **Flick the chip** to flee the whole room as in Classic.
- **Drag the chip onto one card** to put that card under the deck and draw a replacement. The other three stay.

Either use spends the chip until the player clears a room.

Classic deal 132 opens with Dagger (2), Cheese (3), Chimera (12) and Cyclops (10). The planner fled. With a swap available, would you send the Chimera away, gamble on replacing the Dagger with a stronger weapon, or give up the whole room?

**Risk.** Swapping could become a new habit. Count swaps and whole-room retreats separately, then check how often players use either option.

## 2. Weapon sacrifice

Let an equipped weapon hit a monster beyond its [current target limit](gameplay-rulebook.md#combat-and-equipment) once, destroying the weapon in the process.

A Longsword (6) that defeated a Skeleton (4) cannot normally attack a Hydra (13). Sacrifice the sword to take 7 damage, or take 13 barehanded and keep it for a weaker monster.

**Watch for** whether players sometimes keep the weapon. If breaking it always pays, the target limit loses much of its purpose.

## 3. Monster abilities

Give selected monsters distinct effects so their identity changes the order of play.

- **Ogre** gains 2 power when carried into another room.
- **Vampire Lord** reduces healing while visible.
- **Imp** prevents fleeing until defeated.

**Open question.** Classic only allows fleeing before the first play. Defeating the Imp would already close that window. Should its presence simply block fleeing for the room, or should defeating it reopen the choice?

## 4. Dungeon foresight

After two cards have been resolved, reveal the next card on top of the deck. The player can use that information to choose which of the two remaining cards to play and which to carry.

In room 14, this would reveal the other card in the final pair. The [Classic planner could no longer survive](simulation/findings.md#death-can-arrive-much-later-than-the-mistake) on 67.80% of its final-room arrivals.

**Watch for** whether the preview changes the carry decision or simply reveals a forced loss sooner.

## 5. Relics

At the start of a run, offer two random relics. The player chooses one passive ability for the whole run.

- **Whetstone** lets a weapon fight a monster equal in power to its last kill.
- **Canteen** stores up to 3 HP of excess healing.
- **Iron Gloves** reduce barehanded damage by 1.

**Watch for** one relic dominating the choice. Compare how often players pick each relic and which decisions they change because of it.

## If an option is selected

Test one change at a time against the same Classic shuffles where compatible. Save the [required ten-row report](simulation/README.md#required-mechanic-report) for each experiment. Keep extra observations outside the table. In the [human playtest](simulation/findings.md#human-baseline-before-a-change), ask which decision stood out and record whether the player starts another run.
