# Mostly Fatal

*An Entirely Avoidable Adventure*

Confirmed design decisions from Raed’s card design conversation on 18 December 2026.

**All 44 power slots, identities and captions are approved** across 26 monsters, 9 weapons and 9 health items.

## Game direction

Build Mostly Fatal as a separate game using a copy of the original Flutter and Flame UI. Preserve the original project. Replace visible playing-card suits and ranks with illustrated dungeon encounters, type icons and power values. This note records design decisions only.

## Visual direction

Use the [Mostly Fatal visual style guide](visual-style.md) for the shared look of illustrations, interface elements and buttons. The [approved power 4 Skeleton](visual-style.md#monsters) sets the degree of angularity. The [visual comparisons and button examples](../style/examples.html) show how to apply it at different sizes. The [illustrated PDF](../output/pdf/mostly-fatal-visual-style-v2.pdf) includes the reference artwork for use away from the project.

## Card design

Use the [card creation guide](card-creation.md) for new cards and replacements.

**Power 6 revision approved on 18 December 2026.** [Mummy](../cards/assets/monsters/mummy.png) replaces Hobgoblin alongside Imp. Goblin keeps the former Hobgoblin caption. Goblin’s previous line “Small, unpleasant and surprisingly unionised.” is retired. The original Hobgoblin [artwork](../cards/reference/hobgoblin-art.png) and [card](../cards/reference/hobgoblin-card.png) remain available for reference.

| Type | Cards | Power | Border and flags | Ivory icon |
|---|---:|---|---|---|
| Monster | 26 | Two per power from 2 to 14 | Charcoal `#292929` | Skull |
| Weapon | 9 | One per power from 2 to 10 | [Antique Bronze](visual-style.md#antique-bronze-frame-and-flags) `#80602F` with a subtle golden bevel | Crossed swords |
| Health | 9 | One per power from 2 to 10 | [Plain crimson](visual-style.md#health) `#B32626` | [Chiselled heart](../cards/overlays/heart.png) |

### V1.3.3 — Charcoal

**Skeleton Knight V1.3.3** remains the approved reference for the charcoal card layout, proportions and atmosphere. Gargoyle took its power 8 slot in the deck. The playable power 4 Skeleton is a separate design.

See the [card layout and layering notes](visual-style.md#from-transparent-art-to-finished-card).

- Use the portrait layout with a solid type-colour base for the border and matching swallowtail flags. Put the ivory type icon at top left and the power number at top right.
- Give monsters an oversized head, compact proportions, angular shading and a distinct silhouette against an atmospheric dungeon. Keep the illustration legible at card size.
- Keep the bold medieval title, carved divider and smaller flavour text. Monsters use dark ink on rough sandstone. Weapons and Health use ivory lettering inside the shadowed chest.
- Show a single weapon on each weapon card. Health cards range from ordinary food to legendary consumables.

## Writing voice

Use the [Mostly Fatal writing and voice guide](writing-voice.md) for all player-facing text, including generation prompts, editing and review.

Use dry, understated British humour in the spirit of The Hitchhiker’s Guide to the Galaxy. The narrator treats absurd dangers as ordinary facts and never seems to be trying to be funny. Flavour text adds character without changing the rules.

## Monsters

**Artwork approved on 18 December 2026.** Kobold Warrior, Orc, Cyclops, Chimera, Ancient Dragon, Ogre, Cave Troll, Minotaur and Demon Lord use the revised illustrations based on the angular Skeleton. Their powers and captions stay the same.

**Giant Bat approved on 18 December 2026.** The revised bat faces the player head-on, with its chest square to the viewer and both wings level. It keeps power 3 and its original caption.

**Mummy revised on 19 December 2026.** [Mummy](../cards/assets/monsters/mummy.png) stands with her feet apart, one hand on her hip and the other clenched at her side. Amber light catches the edges of her warm stone grey wraps. She keeps the tilted head, kohl-lined amber stare and feminine Egyptian Arabic caption in Latin letters. The [earlier leaning pose](../cards/reference/mummy-leaning.png) and [pillar](../cards/reference/mummy-pillar.png) are archived.

| Power | Tier | Monster | Approved flavour text |
|---:|---|---|---|
| 2 | Pests | Rat | Technically, you're in his house. |
| 2 | Pests | Spider | Has eight legs. Still refuses to walk away. |
| 3 | Pests | Giant Bat | Essentially a mouse with air superiority. |
| 3 | Pests | Slime | Nobody is entirely sure which end bites. |
| 4 | Common enemies | Goblin | Picks his nose. Occasionally someone else's. |
| 4 | Common enemies | Skeleton | Has considerably less to lose than you. |
| 5 | Common enemies | Kobold Warrior | His armour belonged to a considerably larger colleague. |
| 5 | Common enemies | Zombie | “Grrrnnngh… braaagh… mrrrph.” |
| 6 | Warriors | Mummy | Di ebtadet teshokk en shakhabeet el-heetan di heyya elli betlemm el-naas! |
| 6 | Warriors | Imp | A minor inconvenience with major ambitions. |
| 7 | Warriors | Orc | Can count to ten, provided he puts the axe down. |
| 7 | Warriors | Ghoul | Finds funerals rather poorly catered. |
| 8 | Elite enemies | Ogre | Whatever he lacks in intelligence, he also lacks in hygiene. |
| 8 | Elite enemies | Gargoyle | Has strong opinions about pigeons. |
| 9 | Elite enemies | Cave Troll | Has never seen daylight. Daylight is grateful. |
| 9 | Elite enemies | Wraith | A lingering problem in every sense. |
| 10 | Mini-bosses | Cyclops | Remarkably focused. |
| 10 | Mini-bosses | Necromancer | Believes retirement is terribly inefficient. |
| 11 | Mini-bosses | Minotaur | Knows the way out. Won't tell you. |
| 11 | Mini-bosses | Vampire Lord | Hasn’t aged a day. His diet remains strictly human. |
| 12 | Dungeon bosses | Chimera | Suffers from a split personality. Two of them deny it. |
| 12 | Dungeon bosses | Death Knight | Death did very little for his temperament. |
| 13 | Dungeon bosses | Hydra | Beheading it is generally considered encouragement. |
| 13 | Dungeon bosses | Lich King | Has been dying to retire for centuries. |
| 14 | Legendary bosses | Ancient Dragon | Considers your entire civilisation a recent development. |
| 14 | Legendary bosses | Demon Lord | Your arrival was noted in the minutes. |

## Weapons

| Power | Weapon | Approved flavour text |
|---:|---|---|
| 2 | Dagger | For disagreements of a more personal nature. |
| 3 | Short Sword | A longsword, according to the receipt. |
| 4 | War Axe | Originally intended for wood. Branched out. |
| 5 | Morning Star | A dreadful thing to wake up to. |
| 6 | Longsword | For those who value their personal space. |
| 7 | Warhammer | Opens most doors. Even those marked pull. |
| 8 | Battle Axe | Double-edged, for the indecisive. |
| 9 | Greatsword | Requires both hands and most of the corridor. |
| 10 | Dragon Slayer | Named during a particularly optimistic afternoon. |

**Weapon artwork.** The [Dagger](../cards/assets/weapons/dagger.png) is the approved reference for the set. All [nine weapon cards](../style/references/nine-weapon-cards.png) are available in Card Builder with separate illustrations, the [shared dungeon and open chest](../cards/backgrounds/weapons-default.png), [bronze frames and flags](../cards/frames/weapon.png) and ivory overlays. [Golden light](visual-style.md#golden-light-on-cards) catches the weapon and the paving beneath it. The shaded stone stays blue-grey. Greatsword and Dragon Slayer use the [approved longer blades and shorter grips](../style/weapon-studies.md#greatsword-and-dragon-slayer-proportions). On the [approved Dragon Slayer](../style/weapon-studies.md#dragon-slayer-guard), the raised eye looks straight at the player from between the bronze wings.

## Health

| Power | Item | Flavour text |
|---:|---|---|
| 2 | Apple | Keeps the doctor away. Sadly, not the dragon. |
| 3 | Cheese | Has matured considerably more than its owner. |
| 4 | Bread | Freshly baked at some point in history. |
| 5 | Healing Herbs | Medicinal, according to the man who sold them. |
| 6 | Roasted Drumstick | Best not to enquire about the bird. |
| 7 | Health Potion | Shake well. The instructions end rather abruptly here. |
| 8 | Elixir of Life | Now available in a sugar-free formula. Still contains preservatives. |
| 9 | Ambrosia | Food of the gods. Surprisingly high in cholesterol. |
| 10 | Dragon Heart | The previous owner is no longer using it. |

**Health artwork.** The [simplified Apple](../cards/assets/health/apple.png) sets the level of detail for the [nine Health cards](../style/references/nine-health-cards.png). In Card Builder, both Health and Assets list the items in power order. Each illustration includes its contact shadow. The [art studies](../style/health-studies.md#health-illustrations) record the framing for each item.

**Health background and symbol.** All nine Health items use [health-default](../cards/backgrounds/health-default.png), a copy of [Primary](../cards/backgrounds/primary.png) with the same open chest as Weapons. [Golden light](visual-style.md#golden-light-on-cards) falls from the upper left across the item and paving. The shaded arches stay grey. The [plain crimson flags and matching frame](../cards/frames/health.png) sit above the painting. The left flag carries the [chiselled ivory heart](../cards/overlays/heart.png). Its deep V, nicked right edge and pointed base also identify HP on the board. The item, heart, power and lettering are separate layers. [Compare the studies](../style/health-studies.md#crimson-flags-over-the-open-chest--study-7).

## Gameplay reference

See the [Mostly Fatal Gameplay Rulebook](gameplay-rulebook.md) for current rules, worked examples and decisions under review. This section preserves the original gameplay reference.

Raed supplied these Scoundrel rules as the reference for the new game. The deck tables above use illustrated encounters in place of suits.

**Scoundrel** is a single-player dungeon crawler played with a standard deck of cards.

### Setup
- Remove all red Jacks, Queens, Kings and Aces.
- Shuffle the remaining 44 cards.
- Start with 20 HP.
- Deal four face-up cards to form a room.

### Card types

| Suit | Role | Effect |
|---|---|---|
| ♠ Spades | Monster | Deal damage |
| ♣ Clubs | Monster | Deal damage |
| ♥ Hearts | Potion | Restore health |
| ♦ Diamonds | Weapon | Reduce incoming damage |

### Gameplay
- Resolve three of the four cards in any order.
- Carry the remaining card into the next room and draw three more.
- Only one potion per room restores health.
- You can flee by placing the entire room at the bottom of the deck, but never twice consecutively.

### Combat
- **Barehanded:** Take the monster's full damage.
- **Armed:** Take the monster's value minus your weapon's strength, with a minimum of zero damage.
- **Weapon degradation:** Each subsequent monster fought with that weapon must be strictly weaker than the previous one.

For example, with a 10-point sword:

| Monster | Damage taken | Next eligible monster |
|---|---:|---|
| Ace (14) | 4 | 13 or lower |
| Queen (12) | 2 | 11 or lower |
| 8 | 0 | 7 or lower |
| 4 | 0 | 3 or lower |

**The strategic challenge is deciding when to sacrifice health, preserve your weapon, drink a potion or flee.**
