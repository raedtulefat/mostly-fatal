# Mostly Fatal balance formula and 100% baseline

**Status** Classic v1 measured locally on 22 December 2026 · Design decisions remain open

**Created** 2026-12-18 · **Reference** Original 44-card design (v1)

**Gameplay** [Mostly Fatal Gameplay Rulebook](../docs/gameplay-rulebook.md) · [Decisions to review](../docs/gameplay-rulebook.md#decisions-to-review)

**Results** [Classic findings](../docs/simulation/findings.md) · [Offline review](../docs/simulation/baseline/report.html) · [Reproduce or compare](../docs/simulation/README.md)

## Purpose

**How much easier or harder does the dungeon become when we change a card, its power or a rule?**

Keep the original 44-card design fixed at **100%**. A score above 100% means the simulated player wins more often. A score below 100% means the player wins less often. Show the actual win rates alongside the score so a designer can judge the size of a change before adopting it.

100% is a reference point. It makes no claim that the game is perfectly balanced, that every player will win, or that two designs with the same win rate feel identical.

## Scope

### In scope

- Preserve the mechanical reference independently of later edits to the live deck.
- Specify the formula, repeatable simulations, evidence and checks needed to compare a future candidate with that reference.
- Distinguish a change in difficulty from a change in art, names or captions.

### Out of scope

- Adding any cards, restoring the eight excluded cards, changing gameplay or tuning the playable values.
- Automatically adjusting difficulty, setting a target human win rate, changing the player interface or collecting player data.

## Context and current state

The 18 December plan deferred implementation. On 22 December Raed requested a local Classic measurement before changing features, cards or rules. The [gameplay rulebook](../docs/gameplay-rulebook.md) records current rules and proposals. The [deck record](../docs/dungeon-card-game.md#card-design) defines the roster and powers. The [card creation guide](../docs/card-creation.md#1-identify-the-slot) keeps replacements in their existing category and power slot unless a balance change is agreed.

The [frozen inputs](../docs/simulation/baseline/classic.md) record the edition, rules as implemented and strategy. Later rulebook edits leave that snapshot intact. The [points earned in a run](../docs/gameplay-rulebook.md#scoring-a-run) are separate from the win rates used in the balance calculation.

The [playable engine](../game/lib/game/dungeon/run.dart) now deals four cards and starts at 20 HP. The room planner won **1,010 of 10,000 deals (10.10%)**. This rate sets the **100% reference by definition**. The [paired repeat](../docs/simulation/baseline/comparison.json) returned 100% with zero changed outcomes. Six other strategies are reported separately.

## Goals

1. Reproduce a score of exactly 100% when a reference batch with at least one win is compared with itself.
2. Quantify both the relative change in win rate and the absolute change in percentage points.
3. Let a later reviewer replay a comparison and identify which inputs changed.

## Requirements and decisions

### Required results for each mechanic test

Save a separate `result.md` for every new mechanic test following the [reporting procedure](../docs/simulation/README.md#required-mechanic-report). Use the exact [Classic v1 table](../docs/simulation/baseline/result.md) with the same three columns, ten rows, order, blank sample-size directions and plain ↑ and ↓ glyphs. Report each run's own values. Keep the original v0.0.1124 measurements intact and present paired comparisons outside the table.

### Confirmed reference and rules

Start with the 52-card source deck. Remove the jack, queen, king and ace of both hearts and diamonds. These eight cards have no role in the game. The 44 remaining slots map to the following illustrated deck.

| Category | Source | Distribution | Count | Sum of powers |
| --- | --- | --- | ---: | ---: |
| Monsters | Spades and clubs | Two at every power from 2 to 14 | 26 | 208 |
| Weapons | Diamonds | One at every power from 2 to 10 | 9 | 54 |
| Health | Hearts | One at every power from 2 to 10 | 9 | 54 |

Check every slot. Equal totals can conceal a changed distribution. Count both power 6 monsters, Mummy and Imp. Card names, artwork, captions and menu changes carry no mechanical weight.

- **Setup.** Start at 20 HP. Shuffle all 44 cards and deal four face up. The draw pile now contains 40.
- **Rooms.** Resolve three cards in any order. Carry the fourth forward and draw three more while available. Only one potion per room restores health.
- **Fleeing.** Send the entire room to the bottom of the deck. A player cannot flee twice consecutively.
- **Combat.** Barehanded damage equals monster power. With an eligible weapon, damage is the greater of zero and monster power minus weapon power.
- **Weapon use.** To reuse a weapon, the new monster must be strictly weaker than the last monster fought with it. Using a power 10 weapon against monsters of power 14, 12, 8 and 4 deals the player 4, 2, 0 and 0 damage respectively. Immediately after the 8, a second 8 is ineligible.

Weapon power can prevent damage several times. Healing can be wasted. Card order, carryover and fleeing change which choices appear together. The three sums describe the deck and cannot by themselves predict difficulty.

### Proposed calculation

Use one fixed playing strategy for the headline score. Run it against the frozen reference and the proposed design, called the candidate. Use complete, comparable trials and calculate from unrounded counts.

```text
reference win rate = reference wins / reference runs
candidate win rate = candidate wins / candidate runs
balance score (%)  = 100 × candidate win rate / reference win rate
change (points)    = 100 × (candidate win rate − reference win rate)
```

**Illustrative results only.** Assume 2,000 reference wins in 10,000 games. Each candidate also plays 10,000 games.

| Candidate wins | Win rate | Change in percentage points | Balance score | Interpretation |
| ---: | ---: | ---: | ---: | --- |
| 2,400 | 24% | +4 | 120% | Easier |
| 2,200 | 22% | +2 | 110% | Slightly easier |
| 2,000 | 20% | 0 | 100% | Same win rate |
| 1,800 | 18% | −2 | 90% | Slightly harder |
| 1,600 | 16% | −4 | 80% | Harder |

Going from 20% to 24% means 20% more wins over the same number of games, a rise of four percentage points. The score may exceed 100%. These examples set no pass threshold.

If the reference has zero wins, the ratio is undefined. Show the raw results and withhold the score. Zero candidate wins with a positive reference give 0%. Missing, incomplete or incompatible trials receive no score. Never substitute 100% for a failed measurement.

### Proposed simulation procedure

1. **Freeze the reference.** Version the 44 mechanical slots, rules, strategy, simulator, shuffle algorithm and seed list together. Identify each card by a stable slot independent of its display name. Preserve the original reference when live content changes. Any revised benchmark gets its own version and results.
2. **Define how the player decides.** Use the same documented strategy and tie-breaking order on both sides. It can use visible cards and information learned during play. It cannot inspect future draws. Record how it chooses whether to flee, which three cards to resolve and in what order, when to heal, and when to preserve a weapon by fighting barehanded. Report any additional strategies separately.
3. **Play paired games.** Start with a proposed 10,000 distinct seeded shuffles per strategy. Give both designs the same initial slot order for each seed. Let later choices diverge naturally. Reset state between games. If a change prevents pairing, define a new comparison protocol before scoring.
4. **Check each run.** Record one win or loss per side per seed. Preserve a trace for any illegal action, impossible state or unfinished game. Stop the comparison on invalid pairs and report the cause. Never silently drop a seed or count a simulation error as a defeat.
5. **Explain the change.** Report the exact candidate differences, reference and strategy versions, seed set, run counts, wins, losses, raw rates, point change and score. Show how many losses became wins and how many wins became losses. The difference between these counts must equal candidate wins minus reference wins. Include average rooms cleared, damage taken, healing used, damage prevented by weapons and rooms fled to help explain the result.

For different designs, estimate uncertainty in the win-rate change by resampling whole pairs of games together. If the proposed 95% interval includes zero, show the estimate and mark the direction inconclusive. Identical inputs must reproduce identical results for every seed, even if two different designs could achieve the same aggregate score.

### Open questions before calibration

The questions below were open at the time of the first measurement. Classic v1 records the playable defaults so that we can compare future decisions. Measuring them leaves the design choices open. The [strategy and sample](../docs/simulation/baseline/classic.md#fixed-policies) are fixed for this series of comparisons.

| Decision needed | Why it matters |
| --- | --- |
| [When exactly does the player win or die, and how is a short final room resolved?](../docs/gameplay-rulebook.md#the-last-room) | Fourteen ordinary rooms resolve 42 cards, leaving two. The simulator needs a rule for the last two cards. |
| [What is the maximum HP, which health cards share the healing limit, and does using one at full HP spend the allowance?](../docs/gameplay-rulebook.md#healing) | Determines how much of the 54 potential healing can be used. |
| [What is the initial equipment, how does replacement reset weapon eligibility, and does barehanded combat preserve it?](../docs/gameplay-rulebook.md#combat-and-equipment) | Determines which fights an equipped weapon can mitigate. |
| [When can a player flee, how are the returned cards ordered and what happens near deck exhaustion?](../docs/gameplay-rulebook.md#fleeing) | Determines future draws and prevents ambiguous end states. |
| Which strategy, sample size and uncertainty method define this benchmark? | The room planner uses seeds 1–10,000. A paired bootstrap with 2,000 resamples estimates the change. The five examples above remain illustrative. |

## Assumptions, constraints, and dependencies

The simulator runs the same rules and legal moves as the playable board. A second implementation [audited the recorded moves](../docs/simulation/baseline/audit.json). A strategy estimates difficulty for that style of play. Human playtesting remains a separate source of evidence.

## Checklist conventions

- `[ ]` pending. `[>]` accepted work actively underway. `[!]` explicitly deferred or skipped by the user. `[x]` completed with verified evidence.
- Proposed work stays pending. Acceptance of this text grants no implementation permission. Supporting details belong to the package above them.

## Implementation checklist

The following checks apply to the measured Classic v1 snapshot. Keep experimental runs local and retain the reference evidence. Gameplay changes, external services and publishing remain separate decisions.

- [x] **Freeze the v1 reference and record the implemented defaults.**
  - Record the open decisions and a versioned mechanical snapshot. Limit changes to the reference and its test fixtures.
  - Verify each power slot, totals, setup, action legality and terminal examples. Stop before calibration if any outcome remains ambiguous.
- [x] **Build and validate the player strategy and simulation.**
  - Limit work to the simulation model, strategy, replay support and tests. Exercise combat, healing, fleeing, carryover and the final room using known sequences.
  - Verify deterministic replays and legal moves without access to hidden cards. Stop on a rule mismatch, missing outcome or non-terminating run.
- [x] **Calibrate the reference and verify comparison reports.**
  - Limit work to scoring, reporting, tests and a reproducible reference result. Run the agreed paired sample and retain its settings and results.
  - Verify the checks below and audit the report against the original snapshot. Withhold the score on invalid inputs or a zero reference win rate.

## Validation and completion criteria

| Check | Required evidence |
| --- | --- |
| Baseline integrity | All 44 slots match. A test change from powers 2 and 4 to two 3s preserves the sum but fails the distribution check. |
| Rule fidelity | Traces confirm 20 starting HP, 40 cards after the deal, three resolutions, one carried card, healing and flee limits, strict weapon eligibility and the agreed end conditions. |
| Repeatability | Two identical batches reproduce every outcome. With a positive reference rate the score is exactly 100%. A cosmetic rename produces no changed outcomes. |
| Sensitivity | The five illustrative cases reproduce their scores and point changes. A mechanical change appears in the report even if wins are unchanged. |
| Failure handling | No trials, zero reference wins or missing, duplicate or mismatched seeds produce no score. Zero candidate wins with a positive reference yield 0%. Invalid runs remain traceable. |
| Completion | A reviewer can reproduce the measured reference and a comparison from the saved inputs, reconcile every trial and distinguish simulated results from examples. |

## Risks and blockers

The principal risks are an ambiguous rule, a strategy that favours one design, a very low reference win count and accidental changes to the comparison baseline. Resolve the open rules first. Preserve the original inputs, report uncertainty and examine divergent games before making a balance decision. No gameplay change follows automatically from a score.
