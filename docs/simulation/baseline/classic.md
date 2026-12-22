# Classic v1 · Frozen gameplay inputs

**Captured 22 December 2026** from the playable 44-card game at `de518b0c29e29d927075647ec81366493f9185df` (0.0.1124), using [rulebook v1.2](../../gameplay-rulebook.md). The detailed [manifest](manifest.json) fixes the engine, mechanical slots, controllers, metric order, shuffle and ordered seed list. These observations preserve how that build played. Decisions flagged for review in the living rulebook remain open.

## Rules used for this measurement

- Start with 20 of 20 HP and empty hands. Each physical card appears once. Slots 0–25 are two monsters at each power 2–14, 26–34 are weapons at powers 2–10, and 35–43 are health at powers 2–10. Their power totals are 208, 54 and 54. Each monster pair has copies a and b. The two power-six monsters occupy M06a and M06b. Names, captions and art play no role.
- Deal four face up with 40 beneath them. Play any three cards in order. Put the unplayed card first in the next room and add three from the top. Fourteen full rooms resolve 42 cards. The last room contains the carry and the last draw. Resolve both.
- Flee before playing any card in a full room. Send all four to the bottom in displayed order, even with one card left to draw. Deal again at the same room number without spending HP or changing equipment. The replacement cannot be fled. Clearing it restores the option at the next full room. The last room has no flee.
- Equipping always replaces the current weapon and resets its target limit. A weapon prevents up to its power in damage. Its power stays constant. After a weapon fight the next target must be strictly weaker than the last monster fought with this weapon. At power two the weapon is spent. A barehanded fight costs the monster's full power and preserves equipment and limit. Dragging a new weapon onto a monster spends two plays atomically. It is legal only if both plays remain.
- The first health item in a room heals up to 20, spending that room's allowance even at full HP. Each additional one takes a play and restores nothing. Reset the allowance on dealing a room.
- HP at or below zero ends the run immediately, including on card 44. Subtract unresolved monster power in both the room and the draw pile from actual final HP, retaining overkill. The fatal monster has been resolved. Clearing all 44 at positive HP wins and scores remaining HP. If the last play is the first heal in the final room and leaves 20 HP, add its full printed power as a bonus, including when already at 20. Ordinary and bonus victories both count as wins.

## Fixed policies

The [decision code](../../../game/tool/simulation/policies.dart) receives a visible room, legal gestures and, when needed, lines of play ending in that room. The engine may deal the next room internally, but the projected result contains only the visible carry, HP, weapon, last kill and bonus. The policy sees no future cards, loss penalty, deal seed or branch outcomes. It remembers no buried card order.

**Room planner** is the sole difficulty reference. Enumerate single-card plays depth first in board gesture order, stopping at death, room completion or victory. Each path starts from the current state. Take the first highest-valued path. A leading equip and strike becomes one two-card gesture. Replan after every accepted gesture. Ties follow the original room slots, then the equipped source, in board order. A path that dies always loses to survival. Among fatal paths, prefer more cards played and then higher final HP. In the last room maximise survival score.

At an ordinary exit, value a surviving path as `10 × HP + weapon reserve + carry value`. These integer preferences have no effect on actual HP or points.

- Let `ceiling` be 14 for a fresh weapon or the previous weapon kill minus one. Empty hands or a ceiling below two have zero reserve. Otherwise the reserve is `min(weapon power, ceiling) × min(20, 2 × ceiling − 2)`. In room 14 cap it at `6 × weapon power`.
- Value a visible monster at `−6 × power`, a health item at `8 × power` and a weapon at `12 × power`. Only the unplayed card contributes to carry value.
- Where legal, always flee if staying has no surviving line. Otherwise flee if `10 × current HP + current weapon reserve + sum of all four visible card values` equals or exceeds the best exit value. This estimates the cost of deferring the whole hand.
- During development, separate pilot deals starting at 100,001 and 200,001 informed these preferences. They were fixed before measuring seeds 1–10,000. The planner is a heuristic, with no claim of optimal play.

| Other style | Decision rule |
| --- | --- |
| Stand ground | Same room planner, never flee. |
| Always flee | Flee whenever allowed, otherwise use the same room planner. |
| Protect HP | Prefer maximum exit HP with reserve as tie-break. Flee when no path survives or the best loses at least 6 HP. Use the planner's final scoring. |
| Hunt high | Use the largest available heal at 12 HP or below if healing is ready. Otherwise strike the largest eligible monster, equip the strongest visible weapon, flee, take the largest heart, then fight the weakest monster, in that priority order. |
| Left to right | Play the first remaining card, striking with the equipped weapon if legal. |
| Random | Uniformly sample legal gestures, including direct two-card gestures, lethal plays and fleeing. Use a fresh stream initialised with `seed XOR 0x85ebca6b`. |

## Reproducibility boundary

Use native Dart 3.14.3 with Flutter 3.50.3. The shuffle is descending Fisher–Yates over the fixed slot order, driven by Mulberry32 with rejection sampling. Every seed from 1 to 10,000 inclusive contributes one run per style. No combat roll repeats are needed. The archive retains the entire starting order as well as the seed. The 500 choice probes use the midpoints of equal blocks in the ordered list, seeds 11, 31, …, 9,991. The [reproduction guide](../README.md) explains the checks and the [findings](../findings.md) interpret them. Keep this snapshot and the accompanying archive together if the live rules change.
