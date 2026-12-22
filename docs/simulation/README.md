# Testing Classic gameplay

Read the [Classic gameplay baseline](findings.md#classic-gameplay-baseline) or open the [interactive review](baseline/report.html) in a local browser. The report works offline. Expand **Results and improvement goals** to see which way each metric should move. Select a play style, inspect the room chart, then open **See a turning point** to follow both endings of deal 51. The [frozen snapshot](baseline/classic.md) records the rules, controllers and tie-breaks behind the [100% balance reference](../../specs/202612181949-mostly-fatal-balance-formula-and-100-baseline.md).

This adapts the Flank the Enemy evaluation method to a single-player card game. It uses shared seeded encounters, different play styles, replayable actions, choice probes and paired comparisons. There are no opponents or separate combat rolls in Classic. Replaying a shuffle with the same policy checks reproducibility without increasing the sample size.

## Run locally

Use the [game directory](../../game/README.md#run-locally) with its Flutter SDK and dependencies resolved. Run the simulator with native Dart and Git. The optional independent audit uses Python 3.10 or later with no additional packages. No device, player save, analytics or network connection is involved. The game does not import these tools.

```sh
# From game/
dart tool/simulate.dart --help
flutter test --no-pub test/simulation
dart tool/simulate.dart run --size=quick
dart tool/simulate.dart run --styles=planner,stand --seeds=2,51,463 --out=build/simulation/three-deals

ref=../docs/simulation/baseline
dart tool/simulate.dart replay "$ref" --seed=51
dart tool/simulate.dart probe "$ref" --seed=51 --turn=10
dart tool/simulate.dart probe "$ref" --seed=51 --turn=10 --move=0
dart tool/simulate.dart verify "$ref"
python3 tool/simulation/audit.py "$ref"
```

The replay prints the state before each chosen gesture, the remaining card allowance, resulting HP and ending. The probe tests every legal gesture on a planner turn, numbered from 1. Add `--move=CODE` to follow one alternate path. In this example code 0 means flee. Add `--out=NEW_FILE` to save the JSON from replay, probe or compare. The simulator seed identifies an archived shuffle. There is no seed entry field on the game board.

### Reproduce the reference

```sh
ref=../docs/simulation/baseline
out=build/simulation/classic-repeat
dart tool/simulate.dart run --size=full --jobs=4 --out="$out"
dart tool/simulate.dart compare "$ref" "$out"
```

Every run writes to a **fresh** directory. With no `--out` the tool creates a timestamped directory under `build/simulation`. The first pass stores results and the second replays every seed, policy and sampled branch. A run that fails keeps an `INCOMPLETE` marker and diagnostics. An engine error includes the seed, style, starting order, accepted move prefix and current room. Incomplete or modified archives cannot be scored. Keep permanent evidence outside the disposable build directory.

| Run option | Meaning |
| --- | --- |
| `--size=quick`, `standard`, `full` or a number | 100, 1,000, 10,000 or 1–10,000 different shuffles. Quick is the default. |
| `--start=1` | First sequential seed in decimal. Use positive unsigned 32-bit values. |
| `--seeds=2,51,463` | Explicit ordered seeds instead of size and start. Duplicates fail. |
| `--styles=planner,stand,runner,health,hunter,first,random` | All seven by default. Keep planner for a balance comparison. |
| `--probe-seeds=500` | Sample evenly spaced planner deals. Default 5% rounded down with a minimum of one when the planner runs. Zero disables probes. |
| `--jobs=4` | One to eight workers. Work finishes in parallel but evidence stays in seed order. |
| `--variant=NAME --change=DESCRIPTION` | Identify and describe an implemented candidate. These flags label evidence. They never edit the game or inject a rule. |

## Required mechanic report

Every new mechanic test must save its own `result.md`. The simulator generates it in the run's output directory after replaying the games. Include the table when sharing the results. Keep the original [Classic v1 report](baseline/result.md) as the pre-change reference.

- Copy the **Metric**, **Better**, **Result** layout and all ten row labels in the same order. Leave the first two **Better** cells blank. Keep the plain ↑ and ↓ glyphs fixed as design goals, regardless of which way a measurement moved.
- Use the current run's measurements. A dash (—) marks an unavailable measurement. For example, a test without one-move probes still includes the last row. Put comparisons, extra metrics and human playtest notes outside the table.
- Save each experiment in a fresh directory and keep its report with the evidence. Both `verify` and `compare` check the required report against the recorded run. A missing or altered report blocks scoring.

## Evaluate an approved change

1. Keep the archived Classic results unchanged. Start a separate candidate build with one clearly described gameplay difference. Use a different experiment for each hypothesis.
2. For a quick check, compare **two** quick runs over the same seeds. For the headline, use the full 10,000. Keep the slot mapping, shuffle and controller versions fixed. Only the room planner sets the index.
3. Inspect the signed change in percentage points, paired 95% interval, losses that became wins and wins that became losses. Compare repeated play, fleeing, lockouts, healing and how often the last room is reachable. Review examples in both directions. Keep the [human playtest](findings.md#human-baseline-before-a-change) separate.

```sh
# Run from the candidate checkout after making the intended change.
ref=../docs/simulation/baseline
out=../docs/simulation/experiments/candidate-01
dart tool/simulate.dart run --size=full --out="$out" \
  --variant=candidate-01 --change="Describe the exact change here"
dart tool/simulate.dart verify "$out"
dart tool/simulate.dart compare "$ref" "$out" --out="$out/comparison.json"
```

A changed mechanical slot or engine source cannot silently replace Classic. The comparison reports power changes by slot and records the old and new engine identifiers for a rule change. Describe any rule edits in ordinary language with `--change`. A different card count or incompatible slot kinds require a new pairing protocol. Keep v1 intact when adding cards. Future mechanics that change the number of moves, room structure, combat arithmetic or visibility may also need new policies, measurements and an audit before scoring. Replay and verify from the matching engine and simulator revision. Compare already verified archives without executing the previous engine.

**Interpretation.** Divide candidate planner wins by Classic planner wins and multiply by 100 on identical ordered shuffles. Count ordinary and bonus wins. Zero candidate wins gives 0% when the reference is positive. A zero reference leaves the ratio undefined. No trials or missing, duplicate, reordered, incompatible or invalid pairs stop comparison. The [saved repeat](baseline/comparison.json) has 10,000 identical outcomes, no changed trajectories and an index of 100%.

The paired interval uses 2,000 resamples of the 10,000 whole deal differences. The metric is binary, so drawing from the counts of +1, −1 and zero exactly represents resampling the pairs for this statistic. Use a separate Mulberry32 stream seeded with `0x43504c31` and the 50th and 1,950th sorted values. A difference whose interval includes zero is inconclusive. Per-style win rates use Wilson intervals. The intervals describe shuffle variation within these fixed policies. They exclude differences in human skill. The other indicators are descriptive, with their own opportunity counts.

## Evidence and checks

- The [manifest](baseline/manifest.json) stores the ordered seeds, sampled subset, physical slot powers, outcome and metric orders, and Git blob identifiers for the rule engine and simulator sources. The [verification record](baseline/verification.json) binds the manifest, compressed trials, summary and selected records to the replayed run.
- The [compressed JSON lines](baseline/deals.jsonl.gz) have one row per seed. Each stores the full starting permutation and each style's moves, result, count vector and room visits. The [summary](baseline/summary.json) retains raw opportunity counts. The [selected records](baseline/examples.json) add readable card names and step-by-step positions for the viewer.
- Gesture 0 flees. Codes 1–4 take the corresponding card in reading order. Codes 5–8 use the held weapon against that slot. For a new weapon dragged onto a monster, the code is `9 + 4 × weapon slot + target slot` with zero-based slots. The positions do not shift after a card leaves the table.
- A visit contains entry HP, viable exit count, weapon status and action sequence. Final-room exit flags are −1 when survivable and −2 otherwise. Weapon statuses are 0 outside the eligible population, 1 usable, 2 locked and 3 spent. E equips, A attacks, B fights barehanded, H plays a heart and F flees. A direct combo contributes EA. A retreat ends a visit, retains its room number and interrupts a carry streak. The report distinguishes successive room numbers with retreats from illegal consecutive flee gestures.
- Each probe row contains a legal gesture, ending index, rooms cleared, final HP and score. Ending indices 1, 2 and 3 mean defeat, ordinary victory and bonus victory. The planner makes its real choice first. Each branch then forces one move and lets that same planner finish. A retreat can reorder later draws. Branches sharing a deal or prefix are correlated. They never contribute additional trials to the balance calculation.
- The [independent audit](baseline/audit.json) uses a separate implementation of shuffling, move legality, combat, healing, fleeing, final scoring and selected metrics. It checks the legal branch sets and independently enumerates the surviving exits on all sampled full-room openings. It does not make decisions or rate their quality. The Dart replay separately checks probe continuations and reproducibility against the live engine.
