# Health · Art studies

[Health deck](../docs/dungeon-card-game.md#health) · [Card creation guide](../docs/card-creation.md) · [Visual guide](../docs/visual-style.md)

## Health illustrations

On 19 December 2026 Raed approved the [simplified Apple](#apple--study-11) and requested the same treatment across the set. The other eight items each used that transparent Apple as their sole style reference. All nine are in **Card Builder → Card gallery → Health** and **Assets → Health**. The gallery opens on a random item when Health is the saved choice.

<img src="references/nine-health-cards.png" width="888" alt="Nine cards in the shared dungeon, in order from Apple at power 2 to Dragon Heart at power 10.">

The [assembled cards](references/nine-health-cards.png) use the same Flutter layers as the game. Each item and its contact shadow now appear at **60% of their [original size](references/nine-health-cards-v1.png)** in the preview, gallery and Assets. The frame, flags and lettering keep their original size.

The [placement under white light](references/nine-health-cards-v4.png) is unchanged. The finished cards share the enemies’ [golden upper-left light](../docs/visual-style.md#golden-light-on-cards). Look for a lit shoulder on Apple, a broken reflection on the glass and a soft shadow spreading to the right on the paving.

Keep the transparent **1024 × 1536** source canvas intact. Apply the base scale about the centre and move the item down by the number of source pixels in the table. Scale the result to **60%** about the centre, then move it down **68.64 source pixels**. Fit the full canvas into the **1024 × 1110** upper area.

The [first placement at 60% size](references/nine-health-cards-v2.png) used a shared downward offset of 228.8 source pixels. The [previous placement](references/nine-health-cards-v3.png) halved that to 114.4. Reducing the remaining offset by **40%** raises each item and its shadow another **33 pixels** on a 1024-pixel-wide card. The individual adjustments below stay the same.

| Power | Illustration | Shape and light | Base scale | Down (px) |
| ---: | --- | --- | ---: | ---: |
| 2 | [Apple](../cards/assets/health/apple.png) | Uneven red shoulders, one folded leaf and a single warm glint | 100% | 0 |
| 3 | [Cheese](../cards/assets/health/cheese.png) | A deep cut in the point and two broad hollows in the golden face | 100% | 0 |
| 4 | [Bread](../cards/assets/health/bread.png) | Three light cuts across a low brown loaf | 100% | 0 |
| 5 | [Healing Herbs](../cards/assets/health/healing_herbs.png) | Folded leaves and two lavender tips above an ochre tie | 85% | 34 |
| 6 | [Roasted Drumstick](../cards/assets/health/roasted_drumstick.png) | Dark roasted skin at the lower left, ivory bone at the upper right | 90% | 43 |
| 7 | [Health Potion](../cards/assets/health/health_potion.png) | Short cork, bronze collar and a wide pool of red | 91% | 0 |
| 8 | [Elixir of Life](../cards/assets/health/elixir_of_life.png) | Tall turquoise flask with a diamond stopper and a gold foot | 88% | 0 |
| 9 | [Ambrosia](../cards/assets/health/ambrosia.png) | One honey drop over the rim of an indigo bowl | 100% | 0 |
| 10 | [Dragon Heart](../cards/assets/health/dragon_heart.png) | Two swept horns, overlapping scales and a branching ember | 92% | 0 |

<details>
<summary>Generation brief and subject descriptions for powers 3–10</summary>

Use [Apple from Study 11](references/health-apple-v2.png) as the input. Replace `[SUBJECT]` with one of the descriptions below. Generate each item separately with transparency enabled.

```text
Use case: style-transfer. Create a sibling card item for the original Mostly Fatal dungeon game by replacing the apple in the supplied transparent illustration with the following single subject. Use the apple ONLY as a reference for painting style, level of simplicity, warmth, scale and foot position. Change the subject entirely and remove all parts of the apple.

[SUBJECT]

Match the reference's very SIMPLE hand-painted game-art finish precisely. One bold, slightly uneven silhouette made from long edges and short clipped turns. Big quiet planes of local colour, moderate angularity. Paint with a broad brush. Each surface needs just a light-facing plane, a midtone and a deep shadow with a little soft tonal variation. Make the outer contour deliberately angular without adding random jaggedness. Selective warm light from high on the left, a single pale gold catch and a quick turn into a deep, rich shadow to the lower right. Clear and chunky even at 100 pixels wide. No dark outlines, gloss everywhere, repeated triangular facets, photorealism, microtexture, scratches, flecks, canvas grain, fussy highlights or tiny decoration. Stay as simple as the supplied Apple.

Return just this one game item isolated, fully visible in a portrait 1024 × 1536 RGBA PNG, 2:3. The lowest solid point touches the invisible ground at y=1340, with a short soft dark warm-brown contact shadow directly beneath, fading to fully transparent by y=1385. Preserve transparent breathing room above and underneath, centre the subject horizontally, keep its entire width between x=50 and x=974. Fill the space confidently. TRUE TRANSPARENT ALPHA throughout the surrounding air and all gaps. No white fringe, coloured halo, vignette or glow. No backdrop, scenery, floor, table, rock, chest, flags, frame, card, text, numbers, lettering, watermark or additional objects.

3 · Cheese
A single very substantial triangular WEDGE OF GOLDEN CHEESE, unmistakably cut from a round cheese wheel. Three-quarter front view from just above, with a fat tapering point towards the lower left and the thick, high, curved rind at the right. The wedge sits on its broad flat base. Rich buttery golden-yellow cut face, pale warm top face, simple darker burnt honey-orange narrow rind around the outside heel. Three or four large unequal scooped holes with one cutting into the silhouette, one shaded plane per hole, ample quiet space between. A short creamy glint on one top-left corner. No small pits. One solid, chunky piece, no slices or garnish. A broad low form. Top at about y=450 and base at y=1340.

4 · Bread
A single rustic OVAL LOAF OF BREAD, a chunky, heavily risen little dungeon bakery loaf. See the top, front and a little of the left end. Its long axis recedes gently from lower left to upper right. A flattened sole resting firmly at the bottom, broad high shoulders broken into a few purposeful bevels. Three bold diagonal scored slashes baked into the top of the chestnut-brown crust, exposing toasted golden wheat interiors. Let each slash be a single clean wedge with a dark amber edge. Very simple broad shapes. Burnished honey top, russet sides and rich brown underside. No seeds, pores, crumbs, separate slices, plate, cloth or wheat stalks. The loaf is substantial even at thumbnail size. Top about y=455, base at y=1340.

5 · Healing Herbs
One small gathered BUNDLE OF HEALING HERBS tied as a single compact game item. Lower stems angle down left to rest on the ground. A broad, asymmetrical fan of five stout spear-shaped forest and sage-green leaves angles up and right, with two short spikes of muted lavender flower buds rising above. Design each spike as a single blocky tapered cluster, with only two or three big shapes, no individual petals. Deliberate negative gaps, one folded light plane and one dark plane per leaf. Two wraps of broad ochre linen tie around the short stems below, with one short loose tail to the right. No loose leaves, no basket, no pot, no extra plants. Make the whole bundle dense, chunky and legible. Tip near y=235 and cut ends near y=1340.

6 · Roasted Drumstick
One large ROASTED CHICKEN DRUMSTICK resting diagonally on its thick end, the large asymmetric meaty pear-shaped end at LOWER LEFT, narrowing into one short exposed bone angling towards the UPPER RIGHT. A stout warm ivory bone ending in two blunt, joined blocky knuckles. Crackling skin simplified into broad glazed burnt-sienna and red-brown planes with one small broken honey-gold upper-left glint. Rich chestnut darks and a deep underside. Let one crisp angular change of colour suggest the roasted edge of the skin. A clear weighty graphic shape, delicious, not raw. No specks, grill stripes, sprigs, napkin, flames, plate, extra food or additional bones. Bone tip near y=280, plump underside at y=1340.

7 · Health Potion
One unmistakable small HEALTH POTION standing upright. Low, almost spherical clear glass flask with a chunky polygonal silhouette, flat base, stout short neck, a broad glass lip, one big plain brown cork and a single dull bronze band around its neck. Filled three quarters with vivid ruby-red healing liquid, a clearly visible simple sloping meniscus with one vermilion edge. Quiet wine-red shadow and one warm cream glint high on the left of the red chamber. Give the exposed upper glass a restrained transparent smoky blue-grey cast and just a few painted edges. Plain and workmanlike. Only one bottle. NO label, heart, writing, cork grain, wax drips, bubbles, rope, sparkles or fancy ornament. Cork near y=225, flattened base at y=1340. A wide squat silhouette that fills the width.

8 · Elixir of Life
One ELIXIR OF LIFE in a tall, elegant teardrop flask with a flared, broad hexagonal base and high tapering shoulders rising into a slim neck, standing upright. A broad diamond-shaped stopper of luminous pale aquamarine, a simple thick dull-gold collar and a single angular gold cradle around the foot. The main mass is luminous deep turquoise and teal liquid with a crisp mint meniscus visible at the shoulder. A restrained strip of smoky transparent glass rises above, cleanly defined by one mint highlight. A single golden bevel catches warm light on the left. Noble, precious and spare. Only a few large shapes. A different silhouette from a round potion. No label, symbol, etching, chain, sparkles, ornament or bubbles. Strong width in the lower half. Top near y=165, base at y=1340.

9 · Ambrosia
One serving of AMBROSIA, food of the gods, in a short, wide ancient footed bowl. The delicious food is the hero: a high asymmetrical mound of three large, smooth, angular golden peach-like morsels bound together by glossy amber honey, one thick syrup drop folding over the front lip. Two simple olive leaves tucked on one side. The shallow bowl is deep royal indigo with a broad antique-gold rim, two short upturned gold wing-shaped handles and one short flaring golden foot. Each handle is a single elegant gold sweep with two clipped steps. A feast in one bold silhouette. Warm yellow-orange, honey light on the top, plum-blue shadow below. No ornament, scrollwork, engraving, loose fruit, plate, spoon, sparkles, aura, decoration or repeated tiny details. One self-contained offering, upright, near y=340 to y=1340.

10 · Dragon Heart
One legendary DRAGON HEART, a solid, weighty, stylised fantasy relic from a fire dragon. Unmistakable irregular crimson heart silhouette, two powerful rounded-off shoulders of uneven heights, a deep notch between them, tapering to one slightly hooked bottom point seated on the ground. A pair of short thick swept-back black dragon horns emerge from the upper shoulders and curve outward and upward. Two or three large overlapping dark oxblood dragon scales curl around each outer edge, leaving the massive ruby-red centre quiet and exposed. One simple branching molten orange-gold fissure near the centre shines like banked fire, the brightest point of the item. Very few shapes. Form feels organic, on the edge between dragon scale and glowing ember. No blood, anatomical tubes, gore, human organ, eyes, face, dragon character, extra heads, wings, floating crystals, jewellery, pedestals, sparks or surrounding glow. The point rests on its shadow at y=1340, horns rise to y=205.
```

</details>

## Apple · Study 11

**Power 2 · Approved Health reference.** The [second Apple](references/health-apple-v2.png) keeps the uneven shoulders and bent stem. Broad red planes turn into burgundy shadow under a single warm glint. One fold divides the olive leaf into light and shade. The skin is clear of flecks and scuffs.

<img src="references/health-apple-card-v2.png" width="340" alt="A red apple with a single gold highlight, a crooked stem and a folded leaf on the Silver Ash Health card.">

The [card preview](references/health-apple-card-v2.png) shows the Apple before the size and placement changes. The [current card](#health-illustrations) keeps the same illustration and two-line caption.

<details>
<summary>Apple · simplification prompt using Study 10</summary>

```text
Use case: style-transfer. Edit the supplied Apple illustration itself for Mostly Fatal. Simplify its rendering drastically so it looks like a bold, handmade fantasy game item at small phone-card size. Preserve the broad slightly wonky angular silhouette and placement, tilted short stem, single leaf angled up to the right, rich red colour, soft grounding shadow and sense of weight. The change is MUCH LESS DETAIL. Redraw it in a few clean, confident, chunky shapes. About three quarters less visual detail. Think of a broad flat brush with six strokes across the whole fruit.
Use a very large calm scarlet front plane, a vermilion upper-left shoulder, a simple burgundy side and deep warm shadow below. A small, simple, pale honey glint on the upper left. A few decisive clipped corners in the contour and one or two narrow facets where a plane turns. A little soft variation within the large shapes is enough. One small slightly folded olive-green leaf, with just a light half and a dark half around one central fold. One short chunky bent brown stem in two tones. Leave the skin completely clean. Remove EVERY freckle, scrape and bruise. Remove all stipple, specks, scratches, tiny brush strokes, visible canvas, realistic skin, wood grain and delicate leaf veins. Quiet, tactile, dimensional and clearly hand-painted. Avoid a shiny generic cartoon icon, perfect roundness, outlines, a mosaic of triangles, a faceted jewel or photorealism.
One isolated fruit alone in a 1024 × 1536 portrait transparent RGBA PNG. Preserve the original full canvas and padding, leaf and fruit fully contained, foot of fruit at y=1340, a small soft semi-transparent dark contact shadow fading away just below that. Fully transparent zero-alpha empty space elsewhere. No halo or glow or painted colour around the fruit, no backdrop, floor, scenery, frame, text, card UI or decoration.
```

</details>

## Apple · Study 10

**Earlier draft · Too detailed.** The [first Apple](references/health-apple-v1.png) and its short contact shadow share a 1024 × 1536 canvas. The warm left shoulder, crooked stem, notched leaf and small scuff on the right give the fruit an uneven silhouette and a little wear.

<img src="references/health-apple-card-v1.png" width="340" alt="A red apple on grey paving under white light. The chipped ivory heart and power 2 sit on crimson flags above the open chest.">

The [Flutter preview](references/health-apple-card-v1.png) uses the full canvas in the standard 1024 × 1110 item area on [Silver Ash](references/health-silver-v7c.png). The shadow clears the bronze rim. Break the [approved caption](../docs/dungeon-card-game.md#health) after “away.” so each sentence gets its own line.

<details>
<summary>Apple · original generation prompt</summary>

```text
Use case: stylized-concept. A single finished TRANSPARENT game-art cutout, the Apple, a power-2 health item for the original hand-painted dungeon game Mostly Fatal. Only one real-world heirloom red apple with a short crooked woody stem and one attached olive-green leaf. The fruit should look delicious, earthy and just a little battered. Inexpensive and human, not enchanted. A confident, bold and chunky silhouette a player will read instantly at phone size. The shoulders are uneven with a deep natural cleft where the short bent stem seats, left shoulder a little higher, right flank wider, a gently tapered body and two blunt feet at the base. One small worn russet scuff low on one cheek, a handful of tiny golden lenticel freckles, no bite. One folded leaf sweeping up and right with one small torn notch, one central vein. Three-quarter front view from very slightly above, so we see the stem pit as well as the full fruit.
Art direction: high-end hand-painted dark fantasy tabletop RPG inventory illustration, a stylised game asset. Make the OUTER CONTOUR as intentionally angular as hand-carved forms, a few long near-flat runs connected by short clipped turns on the shoulders and base. Preserve the organic weight of fruit. Broad sculptural planes with subtly smaller irregular brush facets following the form, quiet planes of red skin, visible narrow bevels. A few decisive hard edges, softer lost edges within the shadows. Luminous rich crimson and scarlet skin, powerful warm vermilion upper-left planes, smaller golden peach flecks, turned planes falling quickly to deep wine red and warm umber at bottom right. Convincing waxy fruit skin. One broken pale-golden specular catch high on the left shoulder, a sliver of amber rim at the upper left only, deep occlusion under the curl of the leaf. Rich olive leaf with a yellow-green cut edge. Drama and clarity, painterly like a very small fantasy oil painting. No photorealism, no emoji, no flat outline, no generic perfectly round shiny plastic sphere, no mosaic, no regular triangular mesh, no jewel or carved stone.
Output one true RGBA PNG portrait 1024 by 1536 (2:3), with clear transparent air around all sides. Keep the whole apple, crooked stem, leaf and a small soft contact shadow in frame. Centred left to right, target body x=100–924, y=535–1290, leaf tip near y=335. Place a short, soft translucent very dark warm-brown contact shadow directly under the two feet, extending subtly to the right, dissolving to zero opacity by y=1350. This is a shadow of the object alone, on alpha, no painted ground. Natural crisp transparency everywhere else including gaps between the leaf, stem and fruit. NO background, floor, scenery, chest, frame, flag, light beams, sparks, aura, bloom, white halo, border, label, writing, numbers, heart symbol, watermark, hands, creature or additional item. No face. No checkerboard or matte.
```

</details>

## Chiselled heart

The [approved heart](../cards/overlays/heart.png) is about 28% shorter than the [taller draft](references/health-heart-v3.png). Its straight left edge is about 61% longer. The left crown stays a little higher and a single nick interrupts the right edge. The same silhouette appears in ivory on all [nine crimson flags](references/nine-health-cards.png), in red beside HP and in gold in the Health gallery header.

Check the open V, solid centre and short point at 16 pixels. The full transparent square stays centred in the 96 × 96 flag box. The HP counter uses a 27 × 27 box before scaling to fit the board.

<details>
<summary>Built-in image generator · shorter heart with a longer left edge</summary>

The approved revision used the [second render](references/health-heart-v3.png) from the outline and fill passes below.

```text
Edit this exact flat single ivory heart icon into a noticeably shorter, broader, stockier version. The TWO specific edits are very important: (1) Reduce the occupied height by 18 percent at SAME WIDTH, mostly by bringing the long bottom point UP, and (2) DOUBLE THE LENGTH OF THE OUTERMOST LEFT VERTICAL EDGE so the left side has a much longer straight vertical wall before it begins to taper. Let that vertical edge extend much lower toward the point. The resulting ivory heart should measure about 1.28 times as wide as tall with a short, decisive taper to one crisp downward-facing centre point. Preserve the charming uneven hand-cut silhouette of this exact second heart. Its slightly higher, sloping flat left crown, lower flatter right crown, clipped shoulders, deep broad centre V, and just ONE little triangular chip cut into the OUTER RIGHT edge are important. Retain them.
For precise shape on the square canvas, trace the polygon through these points, expressed as percentages of canvas width, height. Start at the upper left end of the long vertical side (3%,27%), go to (14%,17%), (34%,13%), (50%,36%) deep V, (63%,20%), (86%,21%), (97%,34%), (97%,44%), (88%,49%), (94%,50%) chip, (50%,87%) bottom tip, then (3%,54%) lower left and straight up to (3%,27%) closing the long vertical edge. Keep the sides crisp and clean, with sharp corners.
Just ONE solid flat pale warm ivory heart silhouette #FFE6B8, completely opaque filled interior, no details, no border or outlines or drawn lines, no shadows, no dimensional effects or extra chips. No text, labels, coordinates, marks, guides or other subjects. Absolutely clear transparent negative space outside the shape. Match the source square transparent PNG, full heart centred with air above and below.
```

</details>

<details>
<summary>Earlier tall heart · outline and fill prompts</summary>

The outline used [the previous heart](references/health-heart-v2c.png) and [the skull](../cards/overlays/skull.png). The second pass filled a transparent patch, using the first result and the previous heart.

```text
Use case: precise-object-edit. Make ONE replacement for the attached Mostly Fatal Health emblem. Deliver just a single very bold solid ivory HEART pictogram on true transparent alpha, square RGBA PNG. Image 1 is the previous Health heart. REDESIGN ITS OUTER SHAPE to be much more sharply angular and more unmistakably heart shaped, especially at 16 pixels. Image 2 is the companion skull, solely a reference for the decisively hand-cut silhouette, weight and colour. Do not include a skull or a second icon.

Imagine a heraldic dungeon heart carved with a broad chisel in about twelve fearless straight cuts. Two broad, muscular lobes with sliced flat crowns at slightly different angles. Keep the left crown a little higher and the right one a little lower. The two inside top edges plunge into a DEEP and open, clean angular V, a sharp apex about one third down the icon. Strong chamfered upper outer corners and very short near-vertical facets at the widest shoulders. Then TWO LONG unwavering knife-straight diagonals meet at one striking low pointed tip near the vertical centreline. The lower half should clearly be a firm tapering V, like the tip of a shield. Replace the old rounded, bottom-heavy belly. Give a single small angular chisel nick to the outside of the right flank, like one slim, sharp wedge taken out at an oblique angle just below the widest part, opening directly to the transparent outside. Keep it subtle, approximately 8% of the width, never a gaping bite. Big graphic shapes. Each turn a deliberate hard corner with a small handmade asymmetry. Compact, confident and rugged. No curves, bumps, spikes, wings, horns or serrations.

A completely unbroken solid centre. Only ONE flat uniform colour of warm pale bone ivory #FFE6B8, full opacity throughout the silhouette. Absolutely NO shading, gradients, bevel paint, facet lines, cracks, inset graphics, internal holes, glints, shadows, texture, outline, plus sign, glow, lettering, backdrop, other elements, red, or flag. Think flat cut paper. The entire outside including both notches is transparent. Clean anti-aliased perimeter, no matte, no haze, no stray pixels or drop shadow. 1:1 square, front facing, upright, centred optically. Fill about 94 percent of the width and 88 percent of the height. Leave clear transparent space on all four sides. The whole tip must be visible. One single isolated ivory heart icon.
```

```text
Correct ONLY the fill of the first heart. The middle is missing. Flood the entire inside of the silhouette with one completely solid flat, pale golden ivory colour #FFE6B8, including ALL of the central hole, every dark area and any shaded areas. The entire heart must be 100% opaque within its outside edges. Make it one uniform sheet of thick cream paper. Image 2 is a reference for the SOLID, uninterrupted pale ivory fill to use everywhere inside the first heart.

Keep the first image's outer contour exactly as it is. Keep its two angled flat tops, the deep V between them, vertical side cuts, its one small triangular chip opening to the exterior on the right edge, and the long perfectly straight diagonal edges that taper to a sharp low tip at the bottom. The second heart is for colour only. Keep the first heart's sharply pointed, angular design. Single, filled, flat, light ivory heart pictogram like a playing card suit. NO gradient, hole, faint area, ghosting, internal detail, texture, stroke, shadow, lighting, glints, reflection, outlines, border or shading of any kind. Completely clean uniform solid flat pale ivory inside from edge to edge. Only the outside of the shape is transparent. Square 1254 × 1254 RGBA PNG, transparent exterior, centred, entire heart in view.
```

</details>

## Heavier ivory hearts · Study 9

**Earlier selection · C · Chipped edge.** The [previous solid ivory heart](references/health-heart-v2c.png) was the version with the higher left shoulder and a single triangular chip on the right. The corrected version has a solid centre. Keep the uneven outline and the full transparent canvas. The [first heart](references/health-heart-v1.png), A and B remain here for comparison.

<img src="references/health-hearts-v2-comparison.png" width="806" alt="The original heart followed by A, B and C, first on crimson and then in the upper-left flag at phone size">

| Transparent icon | Silhouette | Ivory area relative to the original |
| --- | --- | ---: |
| [A · High left lobe](references/health-heart-v2a.png) | Slanted top edges, broad belly and a point just right of centre | +22% |
| [B · Heavy right lobe](references/health-heart-v2b.png) | One high shoulder, a deeper cleft and a tip sweeping to the left | +23% |
| [C · Chipped edge · Approved](references/health-heart-v2c.png) | Stout sides with one triangular nick on the right | +43% |

The figures compare summed pixel opacity on the original 1254 × 1254 transparent canvases. The archived comparison uses the [Deep Jade study](references/health-jade-v7a.png) without an item. Card Builder pairs [health-default](../cards/backgrounds/health-default.png) with the [Health frame](../cards/frames/health.png) and the same **96 × 96** box centred at **(121, 130)**. Select **health-default** and use **Overlays → Type flag** to hide, show, resize or reset the heart.

<details>
<summary>A · High left lobe · generation prompt</summary>

```text
Make ONE new version of the attached Mostly Fatal Health flag icon. Only the outer contour is changing. Preserve the flat solid pale warm ivory of the reference, the square transparent canvas and the immediately recognisable heart. The user likes its angular character, but the existing outline is too mechanically perfect and the body is too thin. Give this one much MORE solid weight, and deliberately VISIBLE handmade asymmetry, legible even at 16 pixels. Carve its outline freely. Do not trace the symmetrical geometry. Two distinctly UNEQUAL lobes, irregular broad planes, strong chunky shoulders. Extend the full sides farther down, keep a broad belly through the bottom half and a short, strong, slightly off-centre point. Show more mass through genuinely fuller contours, not just scale or rotation. Fill 91–93 percent of the image width and roughly 84–88 percent of its height. The ivory silhouette itself should fill over half of the square and have a comfortable transparent margin all around. Ensure the central V clearly reads between two distinct lobes. Optically centre the whole mark.

DIRECTION A — A hefty hand-cut block heart. The left lobe is broad, HIGH and chunky with a long slightly tilted flat top. The right lobe sits noticeably LOWER with a shorter differently sloped top and a large clipped corner. The angle and width of each of the two top flats MUST differ. The V valley is a little right of centre. Let the sides bulge out one decisive step and come far down, then let the bottom cuts converge to a short, slightly blunt point just RIGHT of the centreline. Use substantial irregular chisel cuts, several unequal straight edges, a massive lower half and no soft curves. Suggest someone carved the entire outline in twelve confident cuts. The top and bottom should look intentionally askew. No damage or notches other than the single V between lobes.

This is a single graphic shape. Clean cut edges and solid, uninterrupted flat ivory fill, same pale warm #FFE6B8 as the reference, no strokes or internal marks. Express the handmade quality entirely through the SHAPE. No surface noise, chips inside, cracks, shading, internal facets, line work, gradients, outlines, shadows, glow, secondary marks, decoration, plus signs, text, red, skull, sword, flags or card. Keep it beautiful and clear at the size of a small mobile game icon. Return ONE icon only on a fully transparent alpha background, square 1254 × 1254 RGBA PNG like the reference. The area outside the silhouette is transparent including the deep notch. No matte, no white fringe, no checkerboard.
```

</details>

<details>
<summary>B · Heavy right lobe · generation prompt</summary>

```text
Make ONE new version of the attached Mostly Fatal Health flag icon. Only the outer contour is changing. Preserve the flat solid pale warm ivory of the reference, the square transparent canvas and the immediately recognisable heart. The user likes its angular character, but the existing outline is too mechanically perfect and the body is too thin. Give this one much MORE solid weight, and deliberately VISIBLE handmade asymmetry, legible even at 16 pixels. Carve its outline freely. Do not trace the symmetrical geometry. Two distinctly UNEQUAL lobes, irregular broad planes, strong chunky shoulders. Extend the full sides farther down, keep a broad belly through the bottom half and a short, strong, slightly off-centre point. Show more mass through genuinely fuller contours, not just scale or rotation. Fill 91–93 percent of the image width and roughly 84–88 percent of its height. The ivory silhouette itself should fill over half of the square and have a comfortable transparent margin all around. Ensure the central V clearly reads between two distinct lobes. Optically centre the whole mark.

DIRECTION B — A plump, lopsided, almost cheeky hand-drawn heart. The RIGHT lobe is the star, much larger, a full head taller, swelling confidently and rolling high over the right side. The left lobe is visibly shorter, wider, tucked a little lower. The deep narrow scooped V is shifted LEFT. Give the heart a strong organic lean, with a big heavy right cheek continuing around in a handful of broad, softly broken angled planes into a short point which sweeps LEFT, ending left of centre. Keep the bottom very broad until the final turn. Rounded shoulders described with short uneven facets, some genuine curvature in between. Neither a generic smooth emoji nor two equal mirrored polygons. Keep the easy, simple cut-paper silhouette with no bite marks or damage.

This is a single graphic shape. Clean cut edges and solid, uninterrupted flat ivory fill, same pale warm #FFE6B8 as the reference, no strokes or internal marks. Express the handmade quality entirely through the SHAPE. No surface noise, chips inside, cracks, shading, internal facets, line work, gradients, outlines, shadows, glow, secondary marks, decoration, plus signs, text, red, skull, sword, flags or card. Keep it beautiful and clear at the size of a small mobile game icon. Return ONE icon only on a fully transparent alpha background, square 1254 × 1254 RGBA PNG like the reference. The area outside the silhouette is transparent including the deep notch. No matte, no white fringe, no checkerboard.
```

</details>

<details>
<summary>C · Chipped edge · generation prompts</summary>

```text
Make ONE new version of the attached Mostly Fatal Health flag icon. Only the outer contour is changing. Preserve the flat solid pale warm ivory of the reference, the square transparent canvas and the immediately recognisable heart. The user likes its angular character, but the existing outline is too mechanically perfect and the body is too thin. Give this one much MORE solid weight, and deliberately VISIBLE handmade asymmetry, legible even at 16 pixels. Carve its outline freely. Do not trace the symmetrical geometry. Two distinctly UNEQUAL lobes, irregular broad planes, strong chunky shoulders. Extend the full sides farther down, keep a broad belly through the bottom half and a short, strong, slightly off-centre point. Show more mass through genuinely fuller contours, not just scale or rotation. Fill 91–93 percent of the image width and roughly 84–88 percent of its height. The ivory silhouette itself should fill over half of the square and have a comfortable transparent margin all around. Ensure the central V clearly reads between two distinct lobes. Optically centre the whole mark.

DIRECTION C — A hefty battered dungeon heart with ONE intentional bite-sized nick in its outline. This heart should feel like a stout, almost square hand-hewn stone token. Two stout unequal crowns: the left has a bold angled roof and the right has a clipped plateau, the V between the lobes cuts deep at a crooked angle. Keep a barrel-like lower body with heavy chamfered corners, two short hard turns and one compact blunt downward point. Cut ONE crisp asymmetrical triangular chip out of the OUTER right flank at its widest point, as if a blade caught the side. This open notch is about 8 percent of the width, large enough to see at icon size. It must open to the transparent exterior. The nick is small enough to keep a strong clear heart symbol. All remaining edges are smooth confident irregular polygon cuts with no distress or other nicks. Leave the whole inside solid and unbroken. A bold rugged little silhouette.

This is a single graphic shape. Clean cut edges and solid, uninterrupted flat ivory fill, same pale warm #FFE6B8 as the reference, no strokes or internal marks. Express the handmade quality entirely through the SHAPE. No surface noise, chips inside, cracks, shading, internal facets, line work, gradients, outlines, shadows, glow, secondary marks, decoration, plus signs, text, red, skull, sword, flags or card. Keep it beautiful and clear at the size of a small mobile game icon. Return ONE icon only on a fully transparent alpha background, square 1254 × 1254 RGBA PNG like the reference. The area outside the silhouette is transparent including the deep notch. No matte, no white fringe, no checkerboard.
```

The first rendering had a transparent patch in the centre. The corrected version above used that rendering and the original Study 8 heart, in that order.

```text
Fix the first image by filling its whole interior with a single fully opaque, flat, pale golden ivory colour. The first heart has an accidental hole in the centre. Completely fill this in. Use the second image only as the reference for its solid uniform ivory colour. Match the unbroken completely flat paint of the second heart exactly. Keep the first image's bulky, slightly crooked, hand-cut silhouette with the single small triangular notch biting into the outer right side. Keep the high left corner and the slightly uneven top lobes. Keep the broad lower edges tapering to one low point. The result should be ONE very thick, solid ivory heart icon, filled entirely from edge to edge with a single light #FFE6B8 colour. It should look like one solid piece of cut cream paper. NO gradient, no hole, no shadow, no glow or shade, no pattern, no black marks, no outlines, no strokes, no details, no border. Keep only the OUTSIDE of the shape transparent. Centred with a small clear margin on all four sides, whole heart visible. Square 1254 by 1254 RGBA PNG on true transparent alpha.
```

</details>

## Ivory heart · Study 8

**Starting point for Study 9.** The [transparent 1254 × 1254 heart](references/health-heart-v1.png) uses the [skull](../cards/overlays/skull.png) and [crossed swords](../cards/overlays/crossed_swords.png) as references for its colour, weight and clipped corners. The centred notch and long diagonals keep the silhouette clear at phone size.

| Icon | Earlier Deep Jade preview | Playing size |
| --- | --- | --- |
| <img src="references/health-heart-v1.png" alt="Solid ivory heart with clipped shoulders and a clear central notch" width="145"> | <img src="references/health-heart-v1-preview.png" alt="Heart on the upper-left crimson flag with the Apple text and power 2" width="256"> | <img src="references/health-heart-v1-phone.png" alt="Heart opposite the two-digit power on Dragon Heart" width="176"> |

A temporary Flutter preview placed the heart in the standard **96 × 96** box centred at **(121, 130)**. All nine Health entries passed the placement and lettering checks. The previews leave the item area empty to show the symbol in context. The draft is outside the live gallery.

<details>
<summary>Generation prompt · skull first, crossed swords second</summary>

```text
Create the third sibling icon for the two supplied Mostly Fatal game UI symbols. IMAGE 1 is the approved monster skull and IMAGE 2 the weapon crossed swords. Use these only as style, colour and size references. Return ONE isolated solid HEALTH HEART symbol alone on a truly transparent square RGBA PNG. No skull, swords, text or flag in the result.

Draw the familiar universal upright heart as one simple, bold, bilaterally symmetric, filled warm pale ivory silhouette. Match the plain flat ivory of those two symbols (target #FFE6B8). A broad, strong heart with two equal chunky top lobes, each with a short horizontal top plane and confidently clipped outer corners. A clear, moderately deep centred V notch between the lobes. Slightly angled short side planes turn decisively into two long meeting diagonals, finishing with one clean centred point at the bottom. The outline should read as a heart first, slightly angular second. Give it the cut corners of the reference skull, with the solid visual weight and clarity of the sword tips. Do not add internal marks. No cleft through the body. Preserve plenty of solid area so it reads at 16 pixels.

ICON ONLY. A completely uniform flat single-colour fill with fully opaque interior and a crisp antialiased perimeter. Real alpha 0 everywhere outside the heart including the top notch and corners. No glow or fringe. No background colour, checkerboard, matte, light spill, stroke, outer rim, border, shadow, engraving, facets inside the shape, reflections, 3D bevel, ornament, plus sign, shine, secondary object, label or watermark. No red. Match both references' square canvas, ideally 1254 by 1254 pixels, with a centred icon occupying about 87% of canvas width and 82% of height. Keep a clean margin on every side and the whole point visible.
```

</details>

## Crimson flags over the open chest · Study 7

**C · Silver Ash.** The [original painting](references/health-silver-v7c.png) was approved by screenshot on 19 December 2026. It records the white daylight and the shade of grey in the stone. The current [health-default](../cards/backgrounds/health-default.png) pairs the [shared dungeon](../cards/backgrounds/primary.png) with the same oak chest. Choose the [crimson set](../cards/frames/health.png) in **Flags and Borders** to see the frame and flags.

[Compare the four chest backgrounds](health-chest-colours.html) · [Original weapon artwork](references/weapon-open-chest-ruins.png) · [Plain red reference](references/health-monster-crimson-v6.png)

<img src="references/health-chest-comparison-v7.png" width="1000" alt="Blue-grey, deep jade, smoky plum and silver ash dungeons with matching plain crimson flags and open wooden chests">

| Background | Stone and light |
| --- | --- |
| Blue-grey | Original weapon scene with a separate crimson frame and flags |
| [A · Deep jade](references/health-jade-v7a.png) | Green stone and pale light from high on the left |
| [B · Smoky plum](references/health-plum-v7b.png) | Violet shadows and a soft lilac shaft of light |
| [C · Silver Ash · Approved](references/health-silver-v7c.png) | Charcoal stone and silver daylight, leaving the chest and flags as the main colour accents |

The three new images are opaque 1024 × 1536 PNGs. Each used the open weapon chest as its first image reference and the red frame study as its second. The built-in generator left small variations in the reds. The comparison applies one shared `#B32626` layer over the frame and flags. Turning the layer off shows each original. At full size, all four cards sampled as `#B32626` at the flag centres and frame edges. The layer leaves the stone and chest untouched.

The temporary Flutter preview tested all nine Health entries with each new background. All 27 layouts fit the existing title, caption and power positions. The heart and item remain separate.

<details>
<summary>A · Deep jade · generation prompt</summary>

```text
Make ONE precise colour study of an existing Mostly Fatal Health card background. Use the FIRST provided image (the empty open CHEST in the ruins) as the master edit target. Preserve its exact camera, outlines, scale, dungeon geometry, original hand-painted angular stone facets, recessed arches, column positions, paving, and empty open chest. This is a tightly controlled change in palette.

Take ONLY the plain crimson outer border and two plain crimson swallowtail flags from IMAGE 2 as the reference for the category colour and shape. In the FIRST image replace the bronze perimeter and both bronze flags with that same simple flat Health red, sRGB #B32626 (179,38,38). Matte and even. Keep them empty and plain. No glints, bevel, piping, folds, facets, texture, fancy trim or gold on the red. Plain solid red border about 21 pixels wide flush to all four canvas edges. Keep the slim horizontal tabs, plain vertical sides and clean V notches of image 2. Left flag from x=54 to 188, right flag x=836 to 968. Start both tabs at y=39, both tips end at y=269, with the upward cuts at y=211. Do not use image 2's scene, flames, colours, or bottom panel.

Change the palette of the interior stone setting of IMAGE 1 ONLY, from the arch down to the paving just above the chest. 
DEEP JADE. Make the dungeon an atmospheric, muted MINERAL GREEN. In the distance use deep pine-green shadows and misty jade midtones (around #345E4C), subtly brighter dusty celadon haze above the floor. Clear green, no blue or cyan. The play of light on the large cut planes of the stone is pale sage-grey with the lightest edges in a delicate warm ivory. The original shaft of pale daylight enters from high on the left, revealing a few floating motes. Neutral darks in the near pillars. Restrained, rich, mysterious, like a quiet well of healing. Keep the red dominant and the green secondary. No neon, magical glow or holiday theme. Keep stone as stone with no moss, vines or vegetation.

The chest itself stays EXACTLY like IMAGE 1. Keep the entire open wooden chest filling the lower third from y=1013 to the bottom frame. Same warm, rich oak, original two bronze corner caps, slim bronze rim across the width, two bronze hinges and shadowed wooden side walls. Preserve the deep hollow interior fading towards pitch black, empty all the way down for future ivory text. No solid bottom panel or sandstone slab. Keep the normal wood and bronze colours, no tint on the chest, no tint on the crimson UI. Strong separation between the atmospheric stone, the original warm chest, and the clean matte red shapes.

Retain the uncluttered dark middle for a separate game item. Keep everything blank as supplied. No new objects or scenery, no plants, no extra lights, no symbols, icon, heart, items, characters, text, numerals, lettering, divider, watermark or label. Single opaque 1024 by 1536 PNG 2:3 game background, full bleed, no additional border or margins.
```

</details>

<details>
<summary>B · Smoky plum · generation prompt</summary>

```text
Make ONE precise colour study of an existing Mostly Fatal Health card background. Use the FIRST provided image (the empty open CHEST in the ruins) as the master edit target. Preserve its exact camera, outlines, scale, dungeon geometry, original hand-painted angular stone facets, recessed arches, column positions, paving, and empty open chest. This is a tightly controlled change in palette.

Take ONLY the plain crimson outer border and two plain crimson swallowtail flags from IMAGE 2 as the reference for the category colour and shape. In the FIRST image replace the bronze perimeter and both bronze flags with that same simple flat Health red, sRGB #B32626 (179,38,38). Matte and even. Keep them empty and plain. No glints, bevel, piping, folds, facets, texture, fancy trim or gold on the red. Plain solid red border about 21 pixels wide flush to all four canvas edges. Keep the slim horizontal tabs, plain vertical sides and clean V notches of image 2. Left flag from x=54 to 188, right flag x=836 to 968. Start both tabs at y=39, both tips end at y=269, with the upward cuts at y=211. Do not use image 2's scene, flames, colours, or bottom panel.

Change the palette of the interior stone setting of IMAGE 1 ONLY, from the arch down to the paving just above the chest. 
SMOKY PLUM. Make the dungeon a rich dusky PURPLE violet. Blackened aubergine near shadows, muted plum mineral midtones in the distant arch (around #553E5F), a thin veil of dusty mauve mist low in the distance. Make the original shaft of pale light from the upper left softly pearl-lilac. Emphasize the cut planes of stone with subdued lavender-grey reflections, allowing the highlights to go almost white on only a couple of exposed edges. The overall stone setting is unmistakably smoky purple and atmospheric rather than pink or blue. Moody, quiet, and velvety. Keep the saturated red at the perimeter. No glowing magic, no fantasy effects.

The chest itself stays EXACTLY like IMAGE 1. Keep the entire open wooden chest filling the lower third from y=1013 to the bottom frame. Same warm, rich oak, original two bronze corner caps, slim bronze rim across the width, two bronze hinges and shadowed wooden side walls. Preserve the deep hollow interior fading towards pitch black, empty all the way down for future ivory text. No solid bottom panel or sandstone slab. Keep the normal wood and bronze colours, no tint on the chest, no tint on the crimson UI. Strong separation between the atmospheric stone, the original warm chest, and the clean matte red shapes.

Retain the uncluttered dark middle for a separate game item. Keep everything blank as supplied. No new objects or scenery, no plants, no extra lights, no symbols, icon, heart, items, characters, text, numerals, lettering, divider, watermark or label. Single opaque 1024 by 1536 PNG 2:3 game background, full bleed, no additional border or margins.
```

</details>

<details>
<summary>C · Silver ash · generation prompt</summary>

```text
Make ONE precise colour study of an existing Mostly Fatal Health card background. Use the FIRST provided image (the empty open CHEST in the ruins) as the master edit target. Preserve its exact camera, outlines, scale, dungeon geometry, original hand-painted angular stone facets, recessed arches, column positions, paving, and empty open chest. This is a tightly controlled change in palette.

Take ONLY the plain crimson outer border and two plain crimson swallowtail flags from IMAGE 2 as the reference for the category colour and shape. In the FIRST image replace the bronze perimeter and both bronze flags with that same simple flat Health red, sRGB #B32626 (179,38,38). Matte and even. Keep them empty and plain. No glints, bevel, piping, folds, facets, texture, fancy trim or gold on the red. Plain solid red border about 21 pixels wide flush to all four canvas edges. Keep the slim horizontal tabs, plain vertical sides and clean V notches of image 2. Left flag from x=54 to 188, right flag x=836 to 968. Start both tabs at y=39, both tips end at y=269, with the upward cuts at y=211. Do not use image 2's scene, flames, colours, or bottom panel.

Change the palette of the interior stone setting of IMAGE 1 ONLY, from the arch down to the paving just above the chest. 
SILVER ASH. Give the entire stone setting a distinctive NEUTRAL monochrome palette of charcoal and silver. Black basalt arch shadows, smoked graphite midtones (#41403F), a soft silver fog in the depth, pale grey limestone catching a clean, luminous alabaster-white shaft of light from high on the left. Natural high-contrast pools of silver daylight on the broken stones of the floor. Keep the centre deep enough for a pale object to pop. Rich tonal separation, with the nearest pillars dark on their sheltered planes and lit on their upper planes. The stonework, air and light must be neutral and almost completely desaturated with no blue, orange, green or sepia hue. The arresting crimson accents and the warm oak-and-bronze chest are the only coloured areas. No snow, ash particles, or surface additions.

The chest itself stays EXACTLY like IMAGE 1. Keep the entire open wooden chest filling the lower third from y=1013 to the bottom frame. Same warm, rich oak, original two bronze corner caps, slim bronze rim across the width, two bronze hinges and shadowed wooden side walls. Preserve the deep hollow interior fading towards pitch black, empty all the way down for future ivory text. No solid bottom panel or sandstone slab. Keep the normal wood and bronze colours, no tint on the chest, no tint on the crimson UI. Strong separation between the atmospheric stone, the original warm chest, and the clean matte red shapes.

Retain the uncluttered dark middle for a separate game item. Keep everything blank as supplied. No new objects or scenery, no plants, no extra lights, no symbols, icon, heart, items, characters, text, numerals, lettering, divider, watermark or label. Single opaque 1024 by 1536 PNG 2:3 game background, full bleed, no additional border or margins.
```

</details>

## Monster layout with Health red · Study 6

**Colour reference only.** The plain red frame and flag treatment carries forward to the open chest. The monster dungeon and sandstone slab were included in this study by mistake.

[Compare Monster and Health](health-colour.html) · [Original monster background](references/enemy-dungeon-original.png)

The comparison renders the original monster background twice. A separate colour layer covers just the frame and flags on the Health card. Toggle **Show Health red** to check alignment. At 1024 × 1536 the frame and both flag centres sampled as crimson `#B32626`. The dungeon and slab matched between the two cards. Turning off the colour layer produced identical cards.

The [generated preview](references/health-monster-crimson-v6.png) shifted the lighting slightly. Keep it as a record of the colour study. Use the shared original art in the comparison as the reference for the layout.

<details>
<summary>Original generation prompt · monster background only</summary>

```text
Strict colour swap on the supplied original artwork. Change ONE colour only. Recolour the charcoal grey (#292929) outer frame and both matching charcoal grey blank flags in the two top corners, including their tiny horizontal top tabs, to the same muted flat crimson red (#B32626). This should look exactly like the original asset with a single palette entry swapped. Keep the subtle existing variation of the charcoal paint after recolouring.

Trace the existing silhouettes EXACTLY, preserving the plain flat finish, same thin top tabs and same two V-shaped flag ends. No changes to any shape or texture. Keep the exact width of the plain outer frame, about 21 pixels. No added borders, shadows, bevels, highlights, outlines, folds, gloss, trim, embellishments, patterns or glow. Both flags stay completely empty. Change absolutely nothing else in the picture: preserve the golden dungeon arches, original warm lighting, sparks, floor, soft focus and the original chipped golden sandstone panel at bottom as they are. Do not redraw the scene. No global tint, no new elements, no lettering, no symbols, no items, no numbers. Preserve the exact framing, all four edges flush to canvas, original 1024 × 1536 opaque portrait. Return just the original illustration with its charcoal frame and two flags recoloured crimson.
```

</details>

## Three variations on cut crimson · Study 5

**Set aside.** The variations moved too far from the monster design. Each option uses [Study 4](references/health-cut-crimson-v4.png) as its only image reference. The three backgrounds are opaque 1024 × 1536 PNGs. All remain outside Card Builder.

| **A · Folded scarlet** | **B · Crimson over charcoal** | **C · Cut ruby** |
| --- | --- | --- |
| [<img src="references/health-folded-scarlet-v5a.png" width="226" alt="Folded scarlet with empty flags and chest">](references/health-folded-scarlet-v5a.png) | [<img src="references/health-charcoal-crimson-v5b.png" width="226" alt="Crimson over charcoal with empty flags and chest">](references/health-charcoal-crimson-v5b.png) | [<img src="references/health-cut-ruby-v5c.png" width="226" alt="Cut ruby with empty flags and chest">](references/health-cut-ruby-v5c.png) |
| A folded lip casts a shadow over the angled ribbon. | A dark second V separates the flag from the stone. | Facets catch the light around a deep red centre. |
| <img src="references/health-folded-scarlet-v5a-preview.png" width="176" alt="Power 10 in the Folded scarlet layout, without item or heart"> | <img src="references/health-charcoal-crimson-v5b-preview.png" width="176" alt="Power 10 in the Crimson over charcoal layout, without item or heart"> | <img src="references/health-cut-ruby-v5c-preview.png" width="176" alt="Power 10 in the Cut ruby layout, without item or heart"> |

The second row of images shows the same Dragon Heart layout at 176 pixels wide. These Flutter previews omit the item and heart to isolate the background. All nine Health entries fit on each design with a single title line, up to two caption lines and the original power placement. The fold in A leaves the least room above the 10.

<details>
<summary>A · Folded scarlet · generation prompt</summary>

```text
Create one new finished Health card BACKGROUND from the supplied Mostly Fatal reference. This is a carefully localized art-direction variation of the thin outer frame and the two blank red flag shapes ONLY. Keep the bold, graphic, contemporary hand-painted game style. The two flags and the rim should immediately read as CRIMSON RED at playing size. Make the change immediately legible at 176 pixels wide while keeping the reference's strong simple geometry. 

ART DIRECTION — FOLDED SCARLET RIBBON. Make the corner flags look like thick, sharply folded strips of vivid scarlet-red material that visibly loop over their supports. Replace the current thin top bars with a substantial folded-over lip made of the red ribbon itself, a bright warm vermilion angle on the top left and two tucked-back angular dark red tabs sticking out just a little on both sides. The folded silhouette at the shoulders is an important part of the change. Model the front in two or three sweeping, asymmetrical angular folds in different rich scarlet paint values. One clearly visible, broad diagonal plane travels down the outer side of each flag, turning sharply into a deep red shadow near one of the two cut tips, like a weighty pennant caught in a tiny breeze. Leave the broad centre clean rich crimson. Keep the forked flag tails and give them a lively angular kick, one point slightly raised, one a touch longer, with a glimpse of folded dark cherry underside. No dangling extra ribbons. No fabric grain, soft wrinkling or thin trim. The slim red border turns over itself in simple broad triangular folded mitres at the four corners to echo the flag folds. A warm bright, spirited silhouette. No charcoal backing, no crystal or metal effect.

Placement and edit boundaries: On a portrait 1024 by 1536 canvas, keep a thin frame of approximately 20px flush to all four edges. Both flags remain in the exact same positions at the top corners, each about 140px wide from y=38 to y=270. Their empty, dark-enough red faces are centred on x=121 and x=903, y=130. Keep a clear uninterrupted quiet plane under a future 96px ivory icon and the future two-digit numeral. Both ends have a sharp swallowtail notch. Keep the flags identical in design. Light from high on the left. Clean, bold hand-painted forms, with intentional changes of plane and short warm red glints confined to upper-left edges. Strong dark contact shadows. No gold, brass, filigree, metallic trim, embroidery, patterns, weathering, ornate decorations, fraying, white outline, neon light or ambient glow on the flags or the frame.

KEEP THE REST OF THE SOURCE IMAGE AS IS, precisely. The cool blue-grey arches, pillars, light shaft from the upper left, tiny dust motes, empty receding mist, stone floor, and the entire open wooden treasure chest are to stay in their exact positions, same colour, same hand-painted quality and perspective. Preserve the original gold-bronze hardware ONLY on the chest. Keep its rim starting at y=1013, two bronze hinges, same wood grain and a totally empty interior fading to black for text added later. Do not change the colour of the chest or of the dungeon, add anything inside, or place anything on the floor. Keep the middle absolutely empty. The flags and chest must be entirely BLANK, no icon, gem, weapon, food, heart, lettering, line, number, logo, text, sticker, watermark or label anywhere. Single flat edge-to-edge opaque portrait game asset, 1024 × 1536 pixels. No mockup, no multi-panel, no alternatives in the image.
```

</details>

<details>
<summary>B · Crimson over charcoal · generation prompt</summary>

```text
Create one new finished Health card BACKGROUND from the supplied Mostly Fatal reference. This is a carefully localized art-direction variation of the thin outer frame and the two blank red flag shapes ONLY. Keep the bold, graphic, contemporary hand-painted game style. The two flags and the rim should immediately read as CRIMSON RED at playing size. Make the change immediately legible at 176 pixels wide while keeping the reference's strong simple geometry. 

ART DIRECTION — CRIMSON OVER CHARCOAL. Design a bold modern layered emblem with exceptional graphic clarity. Both flags have a clean, solid, saturated crimson-red front face suspended over a slightly larger, thick charcoal-black backing. The backing is one strong almost-black beveled swallowtail silhouette extending visibly about 14 pixels beyond the red tips and 7 pixels on either side, for clear separation against the scene. Give it a very clear stepped double V silhouette: red cut above a deeper charcoal cut and the tiniest hint of a red underside. Plain matte red front, just one crisply lit bevel on the upper left edge. The matching short top bars are chunky dark gunmetal charcoal with two clipped ends. Flags should look like raised painted plaques with decisive shapes and a broad clear surface. No fabric, no creases. Red dominates the flag. Use the same two-layer treatment on the entire skinny outer frame: a very dark graphite outer rail with a single crisp inset crimson strip about 9 pixels wide all the way around and simple 45-degree chamfered red inside corners. Give the red line a painted matte face, no light effect. The red faces and black backing should read at a glance. Keep it minimal, bold, sharply cut and tactile. No other ornament.

Placement and edit boundaries: On a portrait 1024 by 1536 canvas, keep a thin frame of approximately 20px flush to all four edges. Both flags remain in the exact same positions at the top corners, each about 140px wide from y=38 to y=270. Their empty, dark-enough red faces are centred on x=121 and x=903, y=130. Keep a clear uninterrupted quiet plane under a future 96px ivory icon and the future two-digit numeral. Both ends have a sharp swallowtail notch. Keep the flags identical in design. Light from high on the left. Clean, bold hand-painted forms, with intentional changes of plane and short warm red glints confined to upper-left edges. Strong dark contact shadows. No gold, brass, filigree, metallic trim, embroidery, patterns, weathering, ornate decorations, fraying, white outline, neon light or ambient glow on the flags or the frame.

KEEP THE REST OF THE SOURCE IMAGE AS IS, precisely. The cool blue-grey arches, pillars, light shaft from the upper left, tiny dust motes, empty receding mist, stone floor, and the entire open wooden treasure chest are to stay in their exact positions, same colour, same hand-painted quality and perspective. Preserve the original gold-bronze hardware ONLY on the chest. Keep its rim starting at y=1013, two bronze hinges, same wood grain and a totally empty interior fading to black for text added later. Do not change the colour of the chest or of the dungeon, add anything inside, or place anything on the floor. Keep the middle absolutely empty. The flags and chest must be entirely BLANK, no icon, gem, weapon, food, heart, lettering, line, number, logo, text, sticker, watermark or label anywhere. Single flat edge-to-edge opaque portrait game asset, 1024 × 1536 pixels. No mockup, no multi-panel, no alternatives in the image.
```

</details>

<details>
<summary>C · Cut ruby · generation prompt</summary>

```text
Create one new finished Health card BACKGROUND from the supplied Mostly Fatal reference. This is a carefully localized art-direction variation of the thin outer frame and the two blank red flag shapes ONLY. Keep the bold, graphic, contemporary hand-painted game style. The two flags and the rim should immediately read as CRIMSON RED at playing size. Make the change immediately legible at 176 pixels wide while keeping the reference's strong simple geometry. 

ART DIRECTION — CUT RUBY. The actual two flag shapes and thin border are made from hand-carved clear red stone with chunky angular light-catching facets, like a beautifully cut saturated red ruby. Each flag remains one solid V-notched swallowtail shape, NOT a cloth flag or an added jewel. There are NO gems mounted on it. Shape a broad, calm deep cherry-crimson centre plane, then visibly cut the silhouette with clipped shoulders and thick sloping red perimeter facets. Paint about five or six large uneven polygon faces around the sides and cut tips. The top-left edges get tiny hot coral reflections, rich raspberry red on the side planes and deep garnet in the bevel underneath. Give the lower V two sharp wedge-like refracting tips with a tiny, high-contrast flash of reflected scarlet inside one facet. Keep the centre of each flag even enough for an ivory symbol. The slim outer border is carved from the same red material, with a few long diagonal planar breaks in the red, concentrated at the four corners. Keep broad unbroken stretches between them. Modern stylized faceted game art, deep colour and selective angular reflections. No crystal spikes, external crystals, sparkles, glass bubbles, bling, ornament, gold, pink tint, rainbow, flares or glow.

Placement and edit boundaries: On a portrait 1024 by 1536 canvas, keep a thin frame of approximately 20px flush to all four edges. Both flags remain in the exact same positions at the top corners, each about 140px wide from y=38 to y=270. Their empty, dark-enough red faces are centred on x=121 and x=903, y=130. Keep a clear uninterrupted quiet plane under a future 96px ivory icon and the future two-digit numeral. Both ends have a sharp swallowtail notch. Keep the flags identical in design. Light from high on the left. Clean, bold hand-painted forms, with intentional changes of plane and short warm red glints confined to upper-left edges. Strong dark contact shadows. No gold, brass, filigree, metallic trim, embroidery, patterns, weathering, ornate decorations, fraying, white outline, neon light or ambient glow on the flags or the frame.

KEEP THE REST OF THE SOURCE IMAGE AS IS, precisely. The cool blue-grey arches, pillars, light shaft from the upper left, tiny dust motes, empty receding mist, stone floor, and the entire open wooden treasure chest are to stay in their exact positions, same colour, same hand-painted quality and perspective. Preserve the original gold-bronze hardware ONLY on the chest. Keep its rim starting at y=1013, two bronze hinges, same wood grain and a totally empty interior fading to black for text added later. Do not change the colour of the chest or of the dungeon, add anything inside, or place anything on the floor. Keep the middle absolutely empty. The flags and chest must be entirely BLANK, no icon, gem, weapon, food, heart, lettering, line, number, logo, text, sticker, watermark or label anywhere. Single flat edge-to-edge opaque portrait game asset, 1024 × 1536 pixels. No mockup, no multi-panel, no alternatives in the image.
```

</details>

## Cut crimson flags · Study 4

**Earlier direction explored in Study 5.** This draft remains outside Card Builder.

<img src="references/health-cut-crimson-v4.png" width="340" alt="Plain crimson flags with angled highlights and dark V-shaped bevels hang over blue-grey ruins and an open wooden chest.">

The [generated example](references/health-cut-crimson-v4.png) starts again from the [weapon background](references/weapon-open-chest-ruins.png). The [Skeleton card](references/skeleton-card.png) supplied the simple flag silhouette and the reference for angular changes of light. Broad crimson faces and a dark lower bevel leave clear space for the ivory overlays. The bronze stays on the chest.

The opaque 1024 × 1536 background leaves the flags, centre and chest empty. A temporary Flutter preview checked all nine Health entries. All titles fit on one line, captions fit within two lines and power 10 fits the right flag.

<details>
<summary>Original generation prompt · weapon background first, Skeleton card second</summary>

```text
Create ONE polished blank background for the Health card in Mostly Fatal. Use IMAGE 1, the empty card with the chest, as the edit target. Keep its exact anatomy, crop and full-bleed composition, including the COOL SLATE BLUE dungeon and entire OPEN CHEST. Change the language of the outer frame and the two blank hanging flags. IMAGE 2 is a style sample ONLY. Borrow the simple, decisively cut V-shaped flags of image 2, the punch of its red, and the bold angular planes and light of that painter's work. Do NOT transfer any lettering, symbols, character, banner contents, weapon, parchment or slab from image 2.

Art direction: clean, punchy, graphic poppy red shapes, like crisply cut painted lacquer in a hand-painted action game. A clear saturated warm crimson local red (#B32626) with a few cherry-red sunlit planes and a shadow side that turns quickly into deep dark red. Use almost flat blocks of red, rich but calm, with a few deliberately placed angled changes of value. No small surface noise. Aim for 2 or 3 large chiseled facets at edges and quiet broad red flag centres. Use light from upper left: a short warm vermilion highlight only where the upper-left plane catches light; cut decisively into shade elsewhere. No luminous outline. Give each flag the confidence of a strong graphic silhouette and some satisfying chunky thickness on the lower V, through a single dark red bevel and cast shadow. Keep the little top bar a simple clipped red plane. Absolutely no cloth pattern or folds. Remove ALL gold rims and trim on flags and border. No weathering, gilt, filigree, studs, jewel, fancy metal detail, or grain on the red surfaces. The strong graphic red should read as a friendly signal immediately at phone size.

Use the same paint on the narrow mitred outer frame with a deeper shaded red side plane and a charcoal-red inner return. Its shape is strong, thin, plain and straight. Keep the frame 20 pixels wide and flush with all 4 outside edges. Leave both matching flag faces blank. Respect the existing coordinates on the 1024 × 1536 canvas, left flag from x=54–187, right x=836–967, both hang from y=38 down to y=268 with the central V notch rising to y=210. No icon, heart, numeral or symbol.

The entire scene inside the frame stays exactly as image 1. Cold slate-blue air, chiselled receding grey stone arches, the angled left shaft of daylight, broken paving and clear empty central space. No green tint, no scene elements added. Preserve the open treasure chest starting at y=1013 with the same perspective, warm natural oak, golden bronze rim, bright bronze corner plates, two hinges, and completely empty dark interior fading into black. The only gold belongs on the existing chest. No changes to the chest or its position. No objects, characters, labels, lines, words, numbers, symbols, text or watermarks anywhere. No mockup. Return one single 1024 × 1536 opaque portrait game background.
```

</details>

## Aged crimson and antique brass · Study 3

**Rejected.** The aged treatment felt dated and out of place in Mostly Fatal. Retained for comparison only.

<img src="references/health-aged-crimson-v3.png" width="340" alt="Two aged crimson banners hang from brass rails. Pale light falls across grey-green arches above an open oak chest.">

The [generated example](references/health-aged-crimson-v3.png) uses [Study 2](references/health-chest-v2.png) as its only reference. Deep crimson cloth and burgundy shadows soften the flags. Thin highlights on the oxblood frame and flag rails echo the bronze fittings on the open chest. A slight moss-green tint in the distant arches distinguishes the room from the weapon background.

The opaque 1024 × 1536 image leaves the centre, flags and chest empty. A temporary Flutter preview checked all nine Health entries with ivory lettering. All titles fit on one line, captions fit within two lines and power 10 fits the right flag.

<details>
<summary>Original generation prompt · Study 2 reference</summary>

```text
Edit the supplied Mostly Fatal blank Health card background into one finished example of AGED CRIMSON WITH ANTIQUE BRASS. Preserve the exact original composition, dimensions, silhouette, camera, and hand-painted angular stonework. The design change is to the materials and colour. Make the two flags feel like timeworn deep crimson cloth from this same dungeon. Remove the luminous electric red outlines and bright vermilion sheen entirely. Each blank swallowtail banner has a rich muted dried-cranberry red face, burgundy and garnet shadows in subtle flat folds, a few faded painted facets catching soft light. Deep unmistakable crimson, still legibly RED at thumbnail size. The broad flag faces are quiet and dark. Keep the crisp V-cuts, matching length, shape and placement exactly. Replace each glowing red hanging rail with a slim antique brass rail, with two restrained worn highlights from above left. A hairline of muted, rubbed brass along the flag edges can catch the same light. No ornaments.

Keep the straight narrow outer frame exactly 20 pixels wide at each edge, flush to the image bounds. It is old dark oxblood-red painted metal. The red painted faces are wider than the bevel and remain dominant, with the warm dull brass showing through sparingly in fine, broken, subtly chipped highlights along the inner bevel. Let the lower and right edges fall into shadow. Warm glints only in a few places, no glow, no vivid red piping, no continuous bright gold line. Tie them visually to the worn bronze hardware of the treasure chest.

In the ruins, make a restrained shift from blue-grey to a lightly moss-tinted grey in the distant haze and stone shadows. Pale grey limestone remains the dominant material, with a whisper of desaturated sage green in recesses. Preserve the same soft shaft of daylight from high on the left, faint dust motes, brooding cool darkness in the receding arches, dramatic faceted light on stone and the exact floor. Keep the entire centre empty. Do not add vegetation, props or scenery. No global green cast. 

Preserve the open chest exactly as in the reference, starting in the same place two thirds down. Keep its original oak colour, lit bronze rim, two corner plates, two hinges and its deep empty interior fading into near-black. It must remain wide and dark for ivory titles later. No changes to chest geometry, no objects, no lid added, no slab.

Return only the single edge-to-edge 1024 × 1536 opaque PNG portrait card background. Leave all flag faces and text areas absolutely blank. No lettering, numbers, heart, symbols, text, divider, item, character, watermark, new motifs or margins.
```

</details>

## Crimson flags and open chest · Study 2

**Earlier draft, retained for comparison.** This study is outside Card Builder.

<img src="references/health-chest-v2.png" width="340" alt="Two crimson flags and a matching frame surround cool stone ruins. The open wooden chest has bronze fittings and a deep, empty interior.">

The [generated Health background](references/health-chest-v2.png) uses the [approved weapon background](references/weapon-open-chest-ruins.png) as its only image reference. The requested change is crimson red on the frame and both flags. Keep the cool shaft of light, stone arches, floor and warm bronze hardware on the chest. The opaque 1024 × 1536 image leaves the flags, item area and chest empty.

A temporary Flutter preview used the weapon card’s ivory text and divider. All nine Health titles fit on one line, all captions fit within two lines and power 10 fits the right flag. The ivory heart and consumable illustrations remain separate.

<details>
<summary>Original generation prompt · weapon background</summary>

```text
Make one precise local colour edit to the supplied game background. Duplicate this exact 1024 × 1536 portrait background, changing ONLY the antique bronze outer picture frame and the two bronze hanging flags at the top to HEALTH CRIMSON RED. Colour target #B32626: rich deep true crimson, wine red in shadow, brighter warm scarlet bevels catching light. Change the gold piping on the flags, their tiny top rails and the fine outer frame bevel to bright lighter red highlights in the same red family. Keep the exact painted texture, folds, lighting and tonal variation in the recoloured material. Preserve both empty V-cut flags, left and right, with exactly the same widths, length, angles and placements. Keep the red frame the same slim width as the input around all four edges.

Everything else stays exactly as supplied. Preserve the original cold blue-grey ruined stone arches, pale upper-left light shaft, faint dust, receding haze, columns, open space, broken stone floor and their exact colours and positions. Preserve the entire open wooden treasure chest at the bottom, including its warm natural brown wood, bronze metal rim, rivets, corner plates and both hinges in their original bronze colour. Its interior must remain deep, dark, empty and fading to black as in the input. Do not tint the chest red. Do not apply a global red tint or red light to the scene. Preserve geometry and detail without redrawing or embellishing. No additions. No words, numbers, icons, hearts, items, characters, dividers or decoration. Keep the full frame flush to all four edges, no cropping, no margins. Return the edited blank card layer alone, fully opaque, 1024 × 1536.
```

</details>

## Forgotten apothecary · Study 1

**Earlier draft, retained for comparison.** This study is outside Card Builder.

<img src="references/health-apothecary-v1.png" width="340" alt="A warm shaft of light falls on an empty stone ledge under a mossy arch. Shelves of clay jars and dried herbs flank the opening. Crimson flags and a sandstone slab are blank.">

The [original generated background](references/health-apothecary-v1.png) is an opaque 1024 × 1536 PNG. The [enemy background](references/enemy-dungeon-original.png) supplied the arch, perspective and sandstone slab. The [weapon background](references/weapon-open-chest-ruins.png) supplied the frame and flag proportions. The paint target for Health is crimson red `#B32626`.

The jars and hanging herbs sit in the shadows at the edges. The warm light from the upper left falls across the bare ledge. Keep the centre clear for the consumable and its contact shadow. The ivory heart, power, title, divider and caption remain separate from the background.

### Layout check

A temporary Flutter preview used the existing card layout and fonts with all nine approved Health entries. Every title fit on one line, every caption fit within two lines and all powers from 2 through 10 fit the right flag. At 176 pixels wide, the Apple, Ambrosia and Dragon Heart captions each ended with a single word on the second line. Check the line breaks again with the finished illustrations. The preview omitted the heart and items.

<details>
<summary>Original generation prompt · enemy reference first, weapon reference second</summary>

```text
Create a finished background layer for a new HEALTH card in the original Mostly Fatal game. A forgotten dungeon apothecary. Use IMAGE 1 as the layout and edit target. Reuse its exact straight-on 2:3 portrait card proportions, high arch, side columns, receding arches and the same big, rough blank sandstone inscription slab below. IMAGE 2 is a secondary reference only for the crisp hand-painted stone facets and the exact geometry of the thin outer frame and two hanging flags. No chest. Only one flat full-bleed game background, 1024 × 1536 pixels, fully opaque.

Give the dungeon the character of a quiet medieval apothecary long since abandoned. Keep the same close, massive round stone arch at the top of the card, with worn, bevelled ash-grey and umber blocks and chips of old moss in their joints. A soft slanting shaft of warm morning light comes in high on the LEFT, grazing the stone, picking out a handful of dust motes and falling on a bare stone work ledge. Subtle, restrained, natural moss and sage-green undertones in the deep shadow. Warm highlights and a sense of cool depth. A narrow recess on the far left behind the pillars holds faint old wooden shelves with a few small, shadowed, unlabelled earthenware apothecary jars. On the far right, tied bunches of dried medicinal leaves hang upside down from a short worn peg, with one wisp of muted dried lavender. Keep all these signs of the apothecary at the outer edges, small, dim and subordinate, fading towards the central arch. No dense vegetation. No busy clutter. Aim for a strong graphic silhouette and tactile hand-painted, chiselled planes. The hard facets catch light on one face and quickly fall to rich dark shadow. Cohesive with both references, slightly mysterious, grounded and atmospheric.

IMPORTANT COMPOSITION: THE MIDDLE OF THE CARD IS COMPLETELY EMPTY for adding a separate item in the game. A dark muted sage-grey misty archway, low contrast and softly receding, stays wide open from x=260 to x=765 and y=235 to y=935. No focal object and no outlined highlights here. The lower FOREGROUND of the scene has a broad empty horizontal stone work ledge extending the full interior width. A gently lit flat top plane, warm grey-brown worn limestone in perspective, at y=925 to 1085, enough clear surface to set an item on, with a narrow chipped darker front edge. Leave the ledge totally clear. Keep the ledge ABOVE and distinct from the sandstone slab.

At about y=1110 on the 1536-pixel high canvas, match the FIRST image's continuous chipped rim of the warm, rough honey sandstone slab. Keep this slab filling the bottom 26 percent right down to the bottom frame. Broad, quiet, evenly lit, pale warm ochre face suitable for dark lettering later. Preserve the clean centre of the slab, the narrow glint on the irregular top, and a few angular shallow cracks at the extreme corners only. No additional panels, no lettering or divider.

Replace the frame and both blank flags with the HEALTH category colour: rich, unmistakably CRIMSON RED, base colour #B32626. Use a straight slim bevelled border about 20 pixels wide running flush along all four edges in deep painted crimson, neat mitred corners, thin red highlights and dark wine-red returns. Both top corner banners have identical crimson-red faces, crisp inward V-cut swallowtails, subtle warm red bevels and a slight shadow behind them. Follow the dimensions and placement of IMAGE 2 exactly: blank left flag from x=54 to 188 and right flag from x=836 to 968, y=39 to 269, V notch rising to y=210. Leave both broad red faces blank and sufficiently dark to place ivory symbols later. Keep the frame and flags RED, no gold or bronze borders.

Return only this one edge-to-edge game background. No surrounding surface, presentation mockup or margins. No words, numbers, letters, glyphs, heart, skull, icon, emblems, trim designs on flags, title, divider, label or watermark anywhere. No person, creature, hero object, apple, potion, food, treasure chest, candle, fire, glowing magic or transparent areas.
```

</details>
