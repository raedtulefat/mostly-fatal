# Classic gameplay review

22 December 2026 · [Offline interactive report](baseline/report.html) · [Numbers by room and play style](baseline/report.md) · [Run another test](README.md)

**Watch the Flee decision first.** The room planner fled in at least three successive room numbers in **8,189 of 10,000 runs**. It still had to play each replacement. In contrast, just **4.32%** of neighbouring cleared rooms repeated the same sequence of three actions. A run can involve different cards and still have a familiar rhythm.

These are results from simulated play. Whether that rhythm is enjoyable, tiresome or invisible to a human player remains unmeasured.

The [five gameplay improvement options](../gameplay-improvement-options.md) explore possible responses to these findings. All five remain open for discussion.

## Classic gameplay baseline

The [original results](baseline/result.md) use the v0.0.1124 deck, rules and legal moves, before testing new mechanics. Each [future mechanic test](README.md#required-mechanic-report) uses this same table with its own measurements.

| Metric | Better | Result |
| --- | :---: | ---: |
| Games simulated |  | 70,000 |
| Unique shuffles |  | 10,000 |
| Best tested strategy win rate | ↑ | 10.10% |
| Average rooms cleared | ↑ | 10.08 of 15 |
| Fled when allowed | ↓ | 70.27% |
| Weapon unable to attack | ↓ | 12.36% |
| Reached the final room | ↑ | 31.37% |
| Repetitive fleeing | ↓ | 81.89% |
| Impossible-to-survive final rooms | ↓ | 67.80% |
| Losses reversible by changing one move | ↑ | 50.45% |

↑ Higher is better. ↓ Lower is better. Blank cells mark fixed sample sizes. Arrows show design preferences. The last seven rows use the room planner. Repetitive fleeing means fleeing in at least three successive room numbers. The last row uses sampled losses only. A dash means no measurement was available.

## What Classic means

We used the [44-card rules as played](baseline/classic.md), including the working answers to the [open design questions](../gameplay-rulebook.md#decisions-to-review). Each of seven styles played the same 10,000 distinct shuffles. The **room planner** is the sole reference for the [balance formula](../../specs/202612181949-mostly-fatal-balance-formula-and-100-baseline.md). It won **1,010 games**, including **six bonus victories**, and lost 8,990. Its 10.10% win rate sets the **100% balance index**. The 95% Wilson interval is 9.52–10.71% for this strategy and distribution of deals.

| Style | Wins per 10,000 | Reached the last room | Mean rooms cleared | Mean flees |
| --- | ---: | ---: | ---: | ---: |
| Room planner | 1,010 | 3,137 | 10.08 | 7.49 |
| Same planner, never flee | 86 | 407 | 6.28 | 0.00 |
| Same planner, always flee when allowed | 179 | 964 | 7.47 | 8.36 |
| Protect HP | 0 | 18 | 10.58 | 4.21 |
| Hunt high | 42 | 138 | 5.79 | 0.79 |
| Left to right | 0 | 0 | 1.80 | 0.00 |
| Random legal gesture | 0 | 0 | 1.74 | 0.41 |

The 70,000 games share 10,000 starting orders. On 8,777 deals none of these policies won. Many other lines exist. We have no estimate of how many deals are unwinnable. A zero in the table applies only to that controller and sample.

## Where the decisions are

### Frequent retreats

The planner fled **74,930 of 106,633** times it could (70.27%). In **63,826** of those retreats (85.18%) the planner could have survived the visible room. The typical reason to investigate is a choice about saving resources for later. In deal 7 you can follow a long stretch of retreats and replacements.

Fleeing selectively gained 983 wins and lost 59 against the otherwise identical planner that never fled. That is **+9.24 percentage points** on the same shuffles, with a paired 95% interval from +8.63 to +9.85. Always fleeing performed considerably worse than selective fleeing. These controller comparisons isolate a policy choice in the current rules. They do not predict what a player would do if the rules changed.

### Room variety and weapon limits

| Observation for the room planner | Count | Reading |
| --- | ---: | --- |
| Multiple viable exits | 148,551 / 181,563 full room visits | 81.82% offered different surviving results before considering a retreat. |
| One viable exit | 15,045 / 181,563 | On 6,213 visits fleeing was also unavailable. Several gestures may still reach the same result. |
| No viable exit | 17,967 / 181,563 | The planner fled 11,104 times. In the other 6,863 it had already fled. |
| Repeated three-action sequence | 3,888 / 90,019 adjacent cleared full rooms | Includes intervening retreats. Restricting to uninterrupted pairs gives 974 / 26,277 (3.71%). |
| Same physical card carried three or more times in succession | 688 / 10,000 runs | Follow deal 10 to inspect an example. |
| Equipped weapon could hit no visible monster | 20,252 / 163,880 armed visits with monsters | 12.36% of eligible observations. Only 1,121 of these locks were a spent weapon. In 4,353 there was no replacement weapon on the table. |
| Chose bare hands with a legal equipped attack on that target | 32,152 / 47,850 barehanded fights | The planner often saved a usable weapon. Bare hands alone would overstate weapon lockouts. |
| Unused healing on played cards | 38,756 / 393,950 potential HP | Includes the health cap and extra items discarded in a room. |

An exit records HP, weapon power, next legal target limit and the carried card's kind and power. With the same carry, discard an exit if another leaves at least as much HP, block and target range. Collapse equivalent orders and cosmetic twins. Different carries always remain separate. This deliberately broad count can include choices a human would dismiss. It cannot tell us how many felt interesting.

### Death can arrive much later than the mistake

Of the planner's 3,137 arrivals in the two-card last room, **2,127 died there (67.80%)**. All 2,127 were already unable to survive both cards on arrival. The planner searches every visible line, so this is expected when it dies. A late death can still reflect an earlier decision. Of the 1,010 wins, **946** included a moment at 5 HP or less. Low health alone is a poor reason to give up.

The Protect HP controller illustrates a measurement trap. It cleared slightly more rooms on average than the room planner, yet only 18 runs reached the final room and none won. Track where players die as well as how far they get.

## A decision worth replaying

**Deal 51, room 4, gesture 10.** At 20 HP the planner held Morning Star (5) with a target limit below 6. The room contained Skeleton (4), Dragon Slayer (10), Cyclops (10) and Vampire Lord (11).

- **Original.** Drag Dragon Slayer onto Vampire Lord. Lose 1 HP. The run eventually reaches the last two cards at 5 HP and dies fighting Ancient Dragon at −5 HP.
- **Alternative.** Flee here and let the same controller make all later choices. The run wins with 4 HP.

Choose **See a turning point** in the [offline review](baseline/report.html), then switch between the original and the winning alternative. Both paths share the first nine gestures.

We repeated this check across **500 evenly spaced deals**. At each of 9,354 room openings, including replacements and short final rooms, we tried every legal first gesture, then handed control back to the same planner. The 72,441 branches include the recorded choices. At least one alternative flipped win or loss on 1,813 visits. **226 of 448 sampled losses** had a winning alternative somewhere along the recorded path. All 52 sampled wins had at least one way to lose. These are hindsight checks, with one intervention per branch. They do not imply that a player could identify the better choice at the time.

## Human baseline before a change

Run a small playtest with the unchanged game before showing players the results above. Leave the optional QA prompt off for the first run. Let them play normally and ask at the end. Record one row per run. Avoid coaching people to flee or mentioning the expected problem.

| Build and run | First room that felt automatic, if any | Most interesting choice and why | Point they wanted to stop, if any | Ending | Would deal again? | Actually started another run? |
| --- | --- | --- | --- | --- | --- | --- |
| Classic · 1 | | | | | | |

For a later comparison, alternate which build people try first and keep the same questions. Compare willingness to replay alongside observed restarts, repeated retreats, weapon lockouts, endings and the matched win-rate change. A variant can improve a particular choice while leaving the win rate unchanged. No human observations have been collected here.

## Checks

Two complete batches with different worker counts produced identical archives and reports. The [paired reproduction](baseline/comparison.json) gave 100%, zero divergent games and no outcome flips. A [separate checker](baseline/audit.json) reconstructed 1,583,482 gestures, checked every ending and enumerated surviving exits in 9,200 sampled full rooms. The Dart replay also checks all sampled continuations.

The [sensitivity checks](baseline/sensitivity.json) used disposable copies on the same 10,000 planner shuffles. Renaming a weapon changed zero games. Reducing only W10 from 10 to 9 yielded 784 wins, down 2.26 percentage points (paired 95% interval from −2.73 to −1.77). There were 193 losses turned into wins and 419 wins turned into losses. These checks exercise the comparison. The playable roster and Classic reference retain the original powers.
