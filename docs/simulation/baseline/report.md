# Mostly Fatal · classic-v1

10000 distinct shuffles · 70000 simulated games · classic-pairs-v1

All styles face the same deals. Both kinds of victory count as wins. These are simulated results. Only the room planner determines the balance index. Test enjoyment with people.

| Metric | Better | Result |
| --- | :---: | ---: |
| Games simulated |  | 70,000 |
| Unique shuffles |  | 10,000 |
| Best tested strategy win rate | ⬆️ | 10.10% |
| Average rooms cleared | ⬆️ | 10.08 of 15 |
| Fled when allowed | ⬇️ | 70.27% |
| Weapon unable to attack | ⬇️ | 12.36% |
| Reached the final room | ⬆️ | 31.37% |
| Repetitive fleeing | ⬇️ | 81.89% |
| Impossible-to-survive final rooms | ⬇️ | 67.80% |
| Losses reversible by changing one move | ⬆️ | 50.45% |

⬆️ Higher is better. ⬇️ Lower is better. Blank cells mark fixed sample sizes. Arrows show design preferences. The last seven rows use the room planner. Repetitive fleeing means fleeing in at least three successive room numbers. The last row uses sampled losses only. A dash means no eligible observations.


| Style | Wins | Bonus included | Losses | Win rate | 95% Wilson interval | Rooms cleared | Damage | Blocked damage | Healing | Flees |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Room planner | 1010 | 6 | 8990 | 10.10% | 9.52–10.71% | 10.08 | 59.07 | 93.03 | 35.52 | 7.49 |
| Stand ground | 86 | 0 | 9914 | 0.86% | 0.70–1.06% | 6.28 | 47.09 | 50.53 | 22.72 | 0.00 |
| Always flee | 179 | 2 | 9821 | 1.79% | 1.55–2.07% | 7.47 | 51.86 | 62.88 | 27.64 | 8.36 |
| Protect HP | 0 | 0 | 10000 | 0.00% | 0.00–0.04% | 10.58 | 54.98 | 70.64 | 30.35 | 4.21 |
| Hunt high | 42 | 0 | 9958 | 0.42% | 0.31–0.57% | 5.79 | 40.16 | 50.00 | 17.26 | 0.79 |
| Left to right | 0 | 0 | 10000 | 0.00% | 0.00–0.04% | 1.80 | 28.67 | 8.03 | 4.56 | 0.00 |
| Random | 0 | 0 | 10000 | 0.00% | 0.00–0.04% | 1.74 | 28.22 | 7.44 | 4.16 | 0.41 |

Amounts from rooms cleared through flees are per game. Damage includes lethal overkill.

| Style | Fled when allowed | Fled in ≥3 successive rooms | Repeated sequence | No eligible target | Unused healing | Multiple exits |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Room planner | 70.27% | 81.89% | 4.32% | 12.36% | 9.84% | 81.82% |
| Stand ground | 0.00% | 0.00% | 4.76% | 13.02% | 12.35% | 78.94% |
| Always flee | 100.00% | 87.81% | 4.27% | 13.85% | 10.79% | 79.86% |
| Protect HP | 36.37% | 27.42% | 3.73% | 32.33% | 37.81% | 78.11% |
| Hunt high | 11.65% | 0.36% | 5.50% | 31.52% | 25.32% | 85.67% |
| Left to right | 0.00% | 0.00% | 1.95% | 30.27% | 48.04% | 83.88% |
| Random | 14.81% | 0.19% | 3.38% | 30.69% | 45.62% | 84.48% |

Repeated sequence compares adjacent cleared full rooms even across a retreat. Weapon eligibility requires an equipped weapon and at least one monster at entry. Unused healing counts lost HP capacity on played items. Multiple exits counts full room visits with two or more distinct, non-dominated surviving outcomes before fleeing.

## Room planner

| Room | Reached | Fled | Deaths | No way out on entry with fleeing unavailable | Deaths per arrival |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 | 10000 | 4574 | 249 | 249 | 2.49% |
| 2 | 9751 | 6441 | 214 | 214 | 2.19% |
| 3 | 9537 | 6676 | 277 | 277 | 2.90% |
| 4 | 9260 | 6623 | 361 | 361 | 3.90% |
| 5 | 8899 | 6293 | 394 | 394 | 4.43% |
| 6 | 8505 | 6045 | 398 | 398 | 4.68% |
| 7 | 8107 | 5769 | 463 | 463 | 5.71% |
| 8 | 7644 | 5537 | 461 | 461 | 6.03% |
| 9 | 7183 | 5386 | 551 | 551 | 7.67% |
| 10 | 6632 | 4995 | 499 | 499 | 7.52% |
| 11 | 6133 | 4694 | 496 | 496 | 8.09% |
| 12 | 5637 | 4416 | 592 | 592 | 10.50% |
| 13 | 5045 | 4028 | 745 | 745 | 14.77% |
| 14 | 4300 | 3453 | 1163 | 1163 | 27.05% |
| 15 | 3137 | 0 | 2127 | 2127 | 67.80% |

## Changing one opening move

Across 500 sampled deals, the planner faced 9354 room visits and 72441 legal opening gestures. Changing one gesture and handing control back to the planner flipped the result in at least one branch on 1813 visits. Of 448 losses, 226 had a winning alternative somewhere along the recorded route. This uses hindsight and does not establish the best possible move.
