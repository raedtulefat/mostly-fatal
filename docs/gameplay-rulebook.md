# Mostly Fatal Gameplay Rulebook v1.2

*An Entirely Avoidable Adventure* · Living rules · 19 December 2026

**Survive the dungeon.** Four cards make a room. Choose three in any order. The fourth goes with you, so it pays to think about what you want to meet again.

[Controls](#playing-a-card) · [First room](#your-first-room) · [Fleeing](#fleeing) · [Combat](#combat-and-equipment) · [Healing](#healing) · [Ending](#the-last-room) · [Scoring](#scoring-a-run) · [Decisions](#decisions-to-review)

**Confirmed** marks agreed rules for the single-player game. **Proposed** marks rules to try while we decide. **Open** marks unanswered questions. The examples use the proposed rules where needed.

The [deck record](dungeon-card-game.md) holds the card names, powers and captions. The [balance specification](../specs/202612181949-mostly-fatal-balance-formula-and-100-baseline.md) describes how to compare changes in difficulty.

## Start a run

**Confirmed.** Start with **20 health points (HP)**. Shuffle all 44 cards together. Deal four face up and leave the other 40 face down. The four visible cards are your first room. Even the Ancient Dragon can be waiting at the entrance.

Read the symbol at the top left of a card and its power at the top right. The caption has no effect on play.

| Card | Symbol | In the deck | What the number means |
| --- | --- | --- | --- |
| [Monster](dungeon-card-game.md#monsters) | Skull | 26, two of each power from 2 to 14 | Damage you take if you fight barehanded |
| [Weapon](dungeon-card-game.md#weapons) | Crossed swords | 9, one of each power from 2 to 10 | Damage the weapon can prevent in a fight |
| [Health](dungeon-card-game.md#health) | Heart | 9, one of each power from 2 to 10 | HP the item can restore |

## Play a room

**Confirmed.** You can [flee](#fleeing) or face the room. If you stay, choose **three cards in any order**, one at a time. Each choice is one move. To *resolve* a card, fight the monster, equip the weapon or use the health item. Finish that action before you choose again.

After your third move, leave the fourth card face up. Draw three more to form the next room. You can leave the same card behind again. Carrying it costs no move.

**Proposed.** Use one deck for the whole run. Set resolved cards aside, keeping your equipped weapon in play. Never shuffle discards back in. Check for [defeat after every move](#the-last-room). If you cannot deal a full room, play the cards that remain.

## Playing a card

**Playable build.** Your HP is at the top. Your weapon sits partly off the bottom edge of the table. Drag a card and hold it over a target to see the cost, damage or healing. Release away from a target to cancel.

**The whole bottom edge plays a room card.** Dropping a monster there always means fighting barehanded, even if it lands on your weapon. For an armed attack, move the weapon onto the monster.

| Drag this | Where it goes | Moves | What happens |
| --- | --- | --- | --- |
| Weapon in the room | Bottom of the table | 1 | Equip it, replacing any weapon you have. |
| Weapon in the room | Monster in the room | 2 | Equip the weapon, then attack. With only one move left, both cards stay put. |
| Equipped weapon | Eligible monster | 1 | Fight and keep the weapon. The monster sets the next limit. |
| Monster | Bottom of the table | 1 | Take full damage. Keep the weapon and its limit. |
| Heart card | Bottom of the table | 1 | Use the item. If you have already healed here, discard it. |

**Tap a card** to turn it over and read its effects. Swipe left, right or up to put it back without spending a move. Swipe down on a room card to play it just as if you had dragged it to the bottom. Swiping down on your equipped weapon simply puts it back.

The red **Flee** chip appears on the deck at the bottom left only when you can [flee](#fleeing). Tap it to flip it like a coin into the middle of the four cards. Flick it and the chip arcs in the direction of your swipe. The farther you drag it, the more times it turns, up to three. Pause before you let go to land it on the spot. Once the chip settles face up, all four cards slide under the deck. With Reduce Motion on, the new room appears immediately.

Dragging a card onto the deck still plays it. A rejected move spends nothing. You can still deliberately take a fatal hit.

The game saves your position locally after each accepted action. **Quit to Menu** keeps an unfinished run. **Continue** restores the same cards, empty spaces, HP, weapon, last kill and room allowances. **Start New Run** and **Restart Run** immediately replace the unfinished run with a fresh deal. Finishing a run clears it. **How to Play** on the main menu deals two practice rooms separately from your save.

## Your first room

Suppose you start unarmed with **20 HP**. You see **Ogre (8)**, **Longsword (6)**, **Skeleton (4)** and **Apple (2)**. There are 40 cards left to draw.

| Move | What you do | HP after the move | What the Longsword can fight next |
| --- | --- | --- | --- |
| 1 | Equip the Longsword. | 20 | Any monster |
| 2 | Fight the Ogre with it. You take 8 − 6 = 2 damage. | 18 | Power 7 or lower |
| 3 | Eat the Apple to recover 2 HP. | 20 | Power 7 or lower |

You can make moves 1 and 2 in one drag. Drop the Longsword onto the Ogre. At 18 HP you still have a choice. Drag the Apple to the bottom of the table for the result above, or drag the equipped Longsword onto the Skeleton. The second attack costs one move and deals no damage to you. You carry the Apple, stay at 18 HP and can next attack a monster of power 3 or less with that sword.

If you ate the Apple, the Skeleton stays. Draw **Orc (7)**, **Bread (4)** and **Hydra (13)**. You now have four cards in front of you and **37** in the draw pile.

**Why leave the Skeleton?** In the second room, you can fight the Orc first and take 1 damage. The Longsword can still defeat the Skeleton for 0 damage. Eat the Bread to return to 20 HP and carry the Hydra forward.

Reverse those fights and the Longsword can only fight monsters of power 3 or less after the Skeleton. You'd face the Orc barehanded, lose 7 HP and finish at 17 HP after the Bread.

## Fleeing

**Confirmed.** Put all four cards, including any carried card, on the bottom of the draw pile. Deal another room. You cannot flee twice in a row. Once you clear a room, you can flee again.

**Proposed.** Decide before you resolve the first card. Keep the four in order, with the carried card first and the rest in draw order. Fleeing costs no HP and leaves your weapon unchanged. You can flee a full room even with only one card left to draw. You cannot flee a short final room.

For example, if the draw pile holds just the Rat and you flee a room containing the Ogre, Longsword, Skeleton and Apple in that order, the next room contains the Rat, Ogre, Longsword and Skeleton. The Apple is now the only card left to draw. You must face this room.

## Combat and equipment

**Confirmed.** Each fight resolves one monster. Choose how to fight it.

| Choice | Damage you take |
| --- | --- |
| Fight barehanded | The monster's full power |
| Use an eligible weapon | Monster power minus weapon power, with a minimum of 0 |

The first time you use a weapon, it can fight any monster. After that, each monster you fight with it must be **strictly weaker than the last monster that weapon defeated**. The weapon's power stays the same. Even if you take 0 damage, the monster you just defeated sets the limit for that weapon.

For example, after the Longsword defeats the Ogre (8), it still prevents up to 6 damage. It can fight the Orc (7), but the Gargoyle (8) is ineligible. After a Rat (2), no weaker monster exists.

**Proposed.** Start unarmed. Choosing a weapon immediately equips it, even if it's weaker. Set aside the old weapon and the monsters it defeated. The replacement starts fresh. Carry your weapon and its last kill into the next room. Fighting barehanded leaves both unchanged, even when you could have used the weapon.

For instance, a Longsword that defeated the Skeleton (4) cannot fight the Hydra (13). Equipping a fresh Dagger (2) lets you fight the Hydra for 11 damage. Check your HP before volunteering.

## Healing

**Confirmed.** Only one potion per room can restore health.

**Proposed.** All nine heart cards share that allowance, including food. The first one you resolve adds its power to your HP, up to a maximum of **20 HP**. Taking it at full health still uses your allowance. Any further heart card you choose in that room counts as a move and is discarded without healing. The allowance resets when you enter the next room.

At 18 HP, Bread (4) restores 2 HP. An Apple (2) taken later in that room restores nothing, even if you've taken damage since. Leave it for the next room and it can heal you there.

## The last room

**Proposed.** Check your HP after each card. At **0 HP or below**, you lose immediately, even on the last card. You win when the draw pile and room are both empty and you have at least **1 HP**.

When you clear your 14th full room, you've resolved 14 × 3 = 42 cards. Rooms you fled don't count. One card is face up and one is still in the draw pile. Turn over that last card. This is a fresh room with **two cards**. Resolve both in either order. You cannot flee.

Suppose you have **3 HP**, no usable weapon, a Zombie (5) and Cheese (3). Fight first and you die before you can eat. Eat first and you go from 3 to 6 HP, then survive the Zombie with **1 HP**. You win.

## Scoring a run

**Proposed.** The outcome comes first. Your score describes how you finished.

| Result | Points | Example |
| --- | --- | --- |
| Survive | Your remaining HP | Finish at 7 HP and score 7. |
| Survive at 20 HP with a health item as your last card | Add the item's full power to 20 | Finish with Dragon Heart (10) and score 30. Your HP stays at 20. |
| Die | Subtract the total power of the remaining monsters from your final HP | At 0 HP, if the two remaining monsters are a Rat (2) and an Ogre (8) in the draw pile, score −10. |

**Open.** On defeat, do face-up monsters you haven't fought count towards the penalty? If you finish at −2 HP, does scoring start from −2 or 0? Can a second health item discarded without healing earn the final card bonus?

**Working choices for playtesting.** Count every unresolved monster, including face-up monsters. Start the calculation from the actual final HP, even when negative. The monster that killed you has already been resolved. Reaching exactly 0 HP on card 44 is a defeat with a score of 0. Only the first heart card used in the last room can earn the bonus. It must be the last card you play and leave you at 20 HP. A discarded second item earns no bonus.

## Decisions to review

The playable build uses the proposed defaults above. The [Classic snapshot](simulation/baseline/classic.md) records them for comparison. These decisions remain open for review.

| Topic | Still to confirm for Mostly Fatal |
| --- | --- |
| [Ending](#the-last-room) | [One deck per run](#play-a-room), immediate defeat, the final two cards and the exact victory check |
| [Healing](#healing) | HP cap, shared allowance, full-health use and extra items |
| [Equipment](#combat-and-equipment) | Starting weapon, mandatory replacement, reset and barehanded fights |
| [Fleeing](#fleeing) | Timing, return order, cost and restrictions near the end of the deck |
| [Player score](#scoring-a-run) | Whether to adopt the scoring system and how to handle its edge cases |

The [balance calculation](../specs/202612181949-mostly-fatal-balance-formula-and-100-baseline.md#proposed-calculation) compares win rates across many runs. In the [Classic baseline](simulation/findings.md), the simulated room planner won 1,010 of 10,000 deals (10.10%). This sets the 100% reference for future comparisons. The points you earn in a single run are separate.

The [gameplay improvement options](gameplay-improvement-options.md) collect ideas for future experiments. None changes the rules above.

## Origins and differences

The starting point is Zach Gage and Kurt Bieg's *Scoundrel*, version 1.0, 15 August 2011, pages 1–2. The [rules transcription](https://nathan-long.com/rules/games/scoundrel/) covers room play, weapon replacement, potions, combat and scoring.

- **Cards.** Mostly Fatal replaces clubs and spades with illustrated monsters, diamonds with weapons and hearts with health items. The [original project reference](dungeon-card-game.md#gameplay-reference) preserves the mapping.
- **Ties.** The original wording is ambiguous. [HowTo.cards](https://howto.cards/en/scoundrel/) allows a tie. [The Descent](https://www.scoundrelcardgame.com/standard-deck) requires a weaker monster. Mostly Fatal has confirmed the stricter rule.
- **Last room.** The original gives the goal without a procedure for a short room. [HowTo.cards](https://howto.cards/en/scoundrel/) suggests facing every remaining card without fleeing. This is the proposal above. The exact return order when fleeing is a separate Mostly Fatal proposal.

## Revision history

When a decision is confirmed, update its rule and example here, remove the resolved question and record the change below. Keep the linked balance questions in step. Preserve any frozen benchmark so later changes can be compared against it.

| Date | Edition | Change |
| --- | --- | --- |
| 22 December 2026 | v1.2 | Linked the first measured Classic baseline. All rules and pending decisions remain as before. |
| 19 December 2026 | v1.2 | Added card flips, directional swipes and the shared bottom drop area. Clarified that an armed attack starts with the weapon. |
| 19 December 2026 | v1.1 | Added the drag and tap controls, both third moves in the opening, local resume, practice and the scoring choices used for playtesting. |
| 18 December 2026 | v1.0 | Collected confirmed mechanics, worked through the opening and ending, and linked the pending decisions to the balance plan. |
