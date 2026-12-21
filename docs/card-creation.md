# Mostly Fatal card creation guide

Use this reference to design a card, replace an existing one or review a revision. Start with the slot. Finish with the assembled card at playing size.

The [deck record](dungeon-card-game.md) holds approved identities, values and captions. The [gameplay rulebook](gameplay-rulebook.md) separates confirmed rules from proposals. The [visual guide](visual-style.md) owns the art direction. The [writing guide](writing-voice.md) owns the voice. This reference brings their rules together. The workflow, comparison questions and blank brief are working aids. They introduce no new mechanics.

## 1. Identify the slot

A replacement keeps its category, power and place in the deck unless a separate balance change is agreed. An additional card needs a deck decision first. Check the [full roster](dungeon-card-game.md#monsters) before proposing a name or a silhouette.

| Category | Allocation in the 44-card deck | Frame and matching flags | Ivory symbol | Subject |
| --- | --- | --- | --- | --- |
| Monster | 26, two at each power 2–14 | Charcoal `#292929` | Skull | One encounter with a distinct silhouette and attitude |
| Weapon | 9, one at each power 2–10 | [Antique Bronze](visual-style.md#antique-bronze-frame-and-flags) `#80602F` with a subtle golden bevel | Crossed swords | A single weapon with a recognisable construction and use |
| Health | 9, one at each power 2–10 | Crimson red `#B32626` | Heart | A consumable, from everyday food to a legendary restorative |

Use illustrated names, type symbols and numbers in place of suits and ranks. The monster tiers in the roster are **Pests** 2–3, **Common enemies** 4–5, **Warriors** 6–7, **Elite enemies** 8–9, **Mini-bosses** 10–11, **Dungeon bosses** 12–13 and **Legendary bosses** 14.

### Keep the gameplay meaning intact

The [gameplay rulebook](gameplay-rulebook.md#start-a-run) starts the player at 20 HP. Four cards form a room. Resolve three in any order and carry one forward. Fleeing sends the whole room to the bottom of the deck and cannot happen twice consecutively. Check how a proposed card reads beside three others.

- A monster deals its full power barehanded. With an eligible weapon, damage is monster power minus weapon strength, floored at zero.
- Each successive monster fought with the same weapon must be strictly weaker than the last one. A new illustration at the same power leaves this comparison intact.
- Only one potion per room restores health under the reference rules. Check the approved rules before promising an effect for a particular consumable.
- A name, prop or joke cannot grant a special ability, extra use or exception. Bring a proposed mechanical change back as a separate decision.

## 2. Find an idea worth a card

For each candidate, give a recognisable name, its role at this power, a silhouette readable at thumbnail size, one revealing detail and a possible comic angle. Compare with the other card at the same power, adjacent ranks and the closest visual relative. What would a player recognise before reading the label?

For a monster, decide what it thinks of the player. Show that in the eyes, posture and one gesture. For a weapon, consider its maker, buyer or practical inconvenience. For health, look at freshness, origin or the reliability of the claim. Keep each idea a draft until chosen.

## 3. Write the name and line

Use the [card writing process](writing-voice.md#writing-a-card). Name the thing plainly. Keep the title to one line. Draft three different observations, choose the most specific and compare it with the entire deck for repeated jokes.

Use dry British understatement. Report the absurdity as routine. Let the picture or title supply half the observation. Leave the final inference to the player. A fragment or a short second sentence can work. Preserve approved exceptions such as Zombie speaking for itself.

The original 44 captions ran from 2 to 10 words, median 7. That is a rhythm reference. The actual limit is two rendered lines. Preserve the approved wording and punctuation in the deck and app. Let layout handle wrapping.

## 4. Direct the illustration

[Charcoal Skeleton Knight V1.3.3](dungeon-card-game.md#v133--charcoal) sets the card proportions, atmosphere and frame. Gargoyle occupies its old power 8 slot. The [power 4 Skeleton](../cards/assets/monsters/skeleton.png) sets the angular finish for new work. Its gold tooth, costume and pose belong to that character.

Use broad hand-painted planes, deliberate corners in the outer silhouette, narrow bevels catching warm upper-left light and deep shadow underneath. Give wood, cloth, metal, fur or liquid their own surface response. Reserve the brightest edge for the focal point. At a distance read the subject, then its attitude, then one small sign of its history.

### Monster construction

- **Required for both hands.** Give every visible [monster finger](visual-style.md#monster-fingers) a square cross-section along its full length. Keep four flat faces through the knuckle bends and finish with a blunt, square tip.
- Start with a three-quarter turn towards picture left and attention back on the player. Change the turn when the body or action warrants it. Direct both eyes at the same target.
- For a common humanoid, try a head around one third of standing height, a compact torso and substantial limbs. Give a beast equivalent emphasis through eyes, muzzle or dominant mass. Preserve natural differences in height.
- Leave clear openings around the face, arms, weapon and legs. Check limb counts, grips and weapon alignment. Keep wings, heads, tail and equipment inside the canvas.
- Match clothing and equipment to role. Save ceremonial detail for appropriate ranks. Give animals distinctive markings or posture. Choose one personal detail that rewards a second look.
- For a fresh alternative, vary pose, clothing, fastening and personal detail together. For a requested refinement, preserve everything except the feature under review.

Use [the monster comparison table](visual-style.md#which-reference-answers-which-question) to choose a reference for the problem at hand. Goblin and Ghoul show proportions and attitude, Rat and Slime show materials, Giant Bat and Hydra show difficult silhouettes. Compare the finished thumbnail with Goblin.

## 5. Assemble the card in layers

| Layer | Contents |
| --- | --- |
| Background | Shared dungeon, light on the paving and either a black lower area, sandstone slab or open chest |
| Flags and Borders | One transparent layer with a coloured border and two matching empty swallowtail flags |
| Entity | Isolated subject, equipment and contact shadow with true transparency |
| Programmatic overlays | Ivory symbol upper left, power upper right, centred title, tapered divider with diamond, then smaller centred flavour text |

Keep lettering, symbols, numbers and divider out of the artwork. The divider follows the title. The caption reflows in the space below it. In **Card Builder → Gallery → Backgrounds**, switch the setting without changing the selected artwork.

| Background | Lower area and lettering | Default flags and border |
| --- | --- | --- |
| [primary](../cards/backgrounds/primary.png) | Solid black below the paving, lettering off at first | None |
| [enemy-default](../cards/backgrounds/enemy-default.png) | Dark ink on chipped sandstone | [Charcoal](../cards/frames/monster.png) with an ivory skull |
| [health-default](../cards/backgrounds/health-default.png) | Ivory inside the oak chest | [Crimson](../cards/frames/health.png) with the [chiselled heart](../cards/overlays/heart.png) |
| [weapons-default](../cards/backgrounds/weapons-default.png) | Ivory inside the same oak chest | [Antique Bronze](../cards/frames/weapon.png) with [crossed swords](../cards/overlays/crossed_swords.png) |

In **Flags and Borders** directly below **Backgrounds**, choose a set or tap the selected set again to remove it. The symbol follows the frame. The ink follows the lower panel. Selecting a new illustration restores its matching combination. Use **Overlays → Type flag** to hide or resize the symbol.

To export the backgrounds, frames and card back, run `flutter test tool/bake_card_layers.dart` from the game directory with `cwebp` on the path. The [exporter](../game/tool/bake_card_layers.dart) uses the archived paintings for the chest, slab and trim and the full-size Two of a Kind print for the back. Keep the paving edge at y = 1128 in the 1024 × 1536 source. Compare the bare backgrounds before inspecting the assembled cards.

Ordinary exports use Primary as painted. To restore the faint beam from the [original painting](../cards/reference/primary-full-beam.png) and the [unlit arch](../cards/reference/primary-no-beam.png), run `flutter test --dart-define=PRIMARY_BEAM_PERCENT=20 tool/bake_card_layers.dart`. This replaces Primary and rebuilds all three defaults. The percentage applies only to the shaft and its glow. The paving and foreground highlights keep their original brightness.

Check the [card edges](visual-style.md#card-edges-and-back) at phone size. The flags must meet the top border on both sides. Check that each frame and both gold lines on the back curve with all four corners.

**Monsters, weapons and Health items** share the [same placement](visual-style.md#from-transparent-art-to-finished-card).

- Generate a full **1024 × 1536 RGBA PNG** with true transparent openings and soft shadow edges. Exclude scenery, checkerboard, matte, halo and baked text. Preserve all source padding.
- Fit the entire canvas proportionally into the upper **1024 × 1110** area, bottom centred. A standard image occupies about **740 × 1110** starting at x = 142. Cropping changes the apparent scale.
- Compare grounded feet with Goblin and Rat near source y = 1430. Skeleton spans approximately y = 246–1445. Use these as landmarks. Keep low creatures low. Give flying creatures air below and a softer detached shadow.
- For weapons, match the [Dagger](../cards/assets/weapons/dagger.png). Set the grip near the lower left and the head or point above it to the right. Compare the silhouette with the [other eight weapons](../style/references/nine-weapon-cards.png) at phone size. Keep every tip clear of both flags.
- For Health, match the [simplified Apple](../cards/assets/health/apple.png). Paint the item in broad planes with one focal highlight. Place the contact point near source y = 1340 and fade the shadow before the chest. Check the [nine items](../style/health-studies.md#health-illustrations) together at 176 pixels wide. Adjust the framing in Card Builder to clear the flags and rim while preserving the full canvas.
- For each new or revised Health item or weapon, record where the base or pommel meets the floor in the [lighting table](../game/lib/menus/card_lighting.dart). Measure the centre (x, y) and half-width of that contact in the original 1024 × 1536 canvas. Flutter adds the [golden light and cast shadow](visual-style.md#golden-light-on-cards). Check that the shadow touches the item, fades before the edge and disappears when the item is hidden.
- Use **mostly-fatal 110** for title and power, **Crimson Pro SemiBold 53** for flavour and **96 × 96** for the skull, crossed swords or heart, in design units. Test a long name and double-digit power before changing shared layout.

## 6. Review and record

1. Review name, role, caption and artwork separately. Keep unapproved alternatives outside the live gallery. A chosen concept still needs final art and wording.
2. Inspect transparency on light, dark and dungeon backgrounds. Check contact, silhouette and eyes at thumbnail size. Check edges, anatomy and equipment enlarged. On both hands, check for flat finger faces, square tips and a clear, intentional gesture.
3. Open **Admin Settings → Card Builder**. Select the asset and enable all four overlays. Check the flags, slab, title, divider and caption together on a phone. Move the size controls and reset them. Confirm the shadow clears the slab.
4. On approval, update the deck record, production artwork, bundled asset and matching card details together. Preserve historical references. Check the Assets list and the card gallery, selection, random preview, power order and the matching background and type flag.
5. Recount slots and verify exact text, two-line fit and power distribution. Record pending decisions explicitly. A rendered draft is still a draft.

## Reusable brief

> Create [number] draft concepts for [category, power, tier] occupying [slot]. Keep [locked details]. Compare each with [same-power neighbour] and [closest visual relative]. Give each a name, distinct silhouette, attitude or use, one personal detail and a comic angle. Explain what distinguishes it at playing size. Keep proposed mechanics separate. After concept selection, draft three captions using the writing guide. For art, use the [universal brief](visual-style.md#reusable-brief) and add the [monster brief](visual-style.md#monster-brief-to-append) where applicable.

## First application · power 6 Warriors

**Settled** — Goblin keeps power 4 and now reads “Picks his nose. Occasionally someone else's.” Imp keeps the other power 6 slot. The deck remains at 44 cards.

**Approved replacement** — [Mummy](../cards/assets/monsters/mummy.png) takes Hobgoblin’s power 6 slot. Keep the [Egyptian Arabic caption](dungeon-card-game.md#monsters) in Latin letters, including the feminine opening “Di ebtadet teshokk”. She calls the tomb inscriptions “shakhabeet el-heetan di” (these scribbles on the walls).

### Mummy · approved pose

Raed selected the second of three firmer stances on 18 December 2026. She plants both feet apart and fixes the player with a weary amber glare. On the viewer’s right, four square-ended fingers rest on her hip. The opposite hand forms a fist clear of her thigh. Keep the bent elbow clear of her waist.

On 19 December 2026 Raed chose warm stone grey for the wraps. Give the linen a muted brown undertone that picks up the colour of the dungeon stone. Keep narrow amber highlights along the upper-left edges of the folds.

Use one transparent figure on the existing dungeon background. Keep the same framing in the preview and both thumbnails. At 92% scale with a 54-unit downward shift, her head sits level with Goblin’s and the contact shadows clear the slab.

### Mummy · earlier studies

The [first studies](../cards/reference/mummy-reactions-study.png) felt too modern for an Egyptian guardian annoyed that someone had entered her pyramid.

The [second set of draft poses](../cards/reference/mummy-gesture-study.png) shows three reactions in an ancient setting, listed here from left to right.

1. She leans forward, one hand on her hip and the other raised with fingertips gathered, waiting for an explanation.
2. She leans against the doorway with arms folded and ankles crossed. The [leaning figure](../cards/reference/mummy-leaning.png) and [carved pillar](../cards/reference/mummy-pillar.png) are archived separately.
3. She points at a red handprint on the stone jamb without breaking eye contact. The handprint echoed the warning sign in an earlier caption.

The [hieroglyph studies](../cards/reference/mummy-hieroglyph-study.png) explored ways to refer to tomb inscriptions. The first sketches used wall carvings. The following drafts kept the existing dungeon background and gave Mummy the signs to carry. The glyphs are illustrative.

1. **[The warning](../cards/reference/mummy-tablet.png).** She holds a broken stone tablet and taps the crocodile carved above a cobra. A crocodile and a snake appear in [the warning from Meni’s tomb at Giza](https://livrepository.liverpool.ac.uk/3000011/1/ColledgeSar_Sep2015.pdf#page=224).
2. **[The double](../cards/reference/mummy-double.png).** She points the way out. A small painted likeness of her on her waist wrap makes the same gesture.
3. **[The fine print](../cards/reference/mummy-linen.png).** She unrolls a strip of her own linen and points to the red cobra among the painted signs.

These studies remain outside the gallery. The approved stance uses no props.
