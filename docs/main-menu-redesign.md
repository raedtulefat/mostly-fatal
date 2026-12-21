# Mostly Fatal · Main menu redesign

*Living specification · Revision 11 · 20 December 2026 · Ready for joint review*

**The dungeon has been expecting you, has made the necessary administrative arrangements, and is reasonably confident you won't be needing a return ticket.**

Treat the main menu as the reception desk of a remarkably well-organised dungeon. The dungeon itself is a recurring character. It has management, employees, administrative procedures, maintenance problems and a remarkably poor visitor retention rate. Carry that personality through loading screens, tutorials, achievements, notifications and death screens as the game grows.

## Review status

**Confirmed direction** — Mobile first. Keep the game functional, obvious to use and consistent with the [writing and voice guide](writing-voice.md) and [visual guide](visual-style.md). Every menu action must work without hovering. Keep the existing Settings and Admin Settings destinations distinct. Open the main menu on web launch and refresh. On every platform, open Admin Settings only when selected from a menu.

**Revision 2 · Confirmed** — Group The Archive, The Graveyard and Statistics under Records. Use one button type for every main menu action. Keep unfinished destinations visible and disabled. Styling refinements will follow.

**For review** — Remaining layout details, features, sample lines, animation timings and order of work below are proposals. Inclusion here does not approve replacement copy or change the running game. The existing title, subtitle and [deck decisions](dungeon-card-game.md) remain in effect.

**Revision 11 · Starting and resuming** — Start New Run replaces an unfinished run in one tap. The Continue button shows only its centred label for a saved run.

**Revision 10 · Playable game** — Continue resumes the current local run. How to Play uses the [opening example](gameplay-rulebook.md#your-first-room) in a separate two-room practice game. Records and Daily Misfortune remain disabled.

**Revision 9 · Fixed chain anchors** — Each chain pivots around its own fixed point on the top edge. Both lower ends follow the same arc with the sign, keeping it level.

**Revision 8 · Hanging sign motion** — Split the illustration into the stone and two chain strips at render time. Let the board sway gently and respond to a tap with a stronger swing that settles. Keep the lettering rigid and respect reduced motion.

**Revision 7 · Title artwork** — Use one fixed illustrated sandstone slab with irregular chipped edges, deep hand-cut title, diamond divider and subtitle. Extend the iron chains above the stone for safe-area clearance. Only the buttons retain procedural edges in this composition.

**Revision 6 · Earlier placement study** — Replace the white emblem and title with a static sandstone sign hanging from two chains. Set the live title in mostly-fatal and the subtitle in Crimson Pro with the card divider between them. Leave the desk visible. Review placement before any animation.

**Revision 5 · Confirmed** — Use seeded geometry and a procedural material shader across all game menu buttons. Keep the rectangular touch area fixed. The shape stays stable across presses and resizing. Admin Settings → Button Builder controls carving, surface and lighting. A locked seed preserves a chosen family of shapes.

**Revision 4 · Confirmed** — Option B. Each enabled button has physical depression, sound and a unique destination transition. Explore hand-rendered stone with individually chipped, uneven edges. Review the visual concept before coding.

**Revision 3** — Replaced individual button flavour suggestions with a touch-first interaction proposal.

**Revision 1** — Established mobile-first controls. As decisions change, update the relevant sections in this document and record the decision here.

## 1. Main menu layout

All seven buttons use the same shape, dimensions, typography and spacing. Use the shared disabled state for unavailable actions. Keep labels readable and ignore taps on unavailable buttons.

| Order | Main menu button | Current behaviour |
| --- | --- | --- |
| 1 | Start New Run | Active · immediately replaces an unfinished run |
| 2 | Continue | Resumes a local run · disabled without one |
| 3 | How to Play | Opens two practice rooms with the real cards and controls |
| 4 | Records | Disabled · groups The Archive, The Graveyard and Statistics |
| 5 | Daily Misfortune | Disabled pending daily challenge |
| 6 | Settings | Active · opens player settings |
| 7 | Admin Settings | Active · opens existing admin tools |

Keep the active actions within easy reach. Scale the sign to leave room for the buttons and allow scrolling on short screens. Show the current version. The notice, death count and decorative changes below remain proposals.

Use the custom Mostly Fatal lettering for the title, a firelit dungeon archway and a sandstone sign hanging from two chains. Use broad, readable sandstone controls with a lit bevel, a darker lower edge and a quiet face behind the label. Use the [button examples](visual-style.md#interface-and-buttons) for shape and contrast only. The touch behaviour below governs this screen.

### Touch and accessibility

- One tap activates an enabled action immediately. Never require a preview tap, long press or second tap to use a menu button.
- No flavour appears on hover, keyboard focus or press. Use the visible dungeon notice for menu flavour. Give one joke room to land at a time.
- Keep touch targets at least 48 × 48 logical pixels. Depress the face and label together by about two pixels without moving the hit area. Keep controls stable when a notice changes.
- Preserve visible keyboard focus and accessible names. Give every important action and restriction a literal text equivalent. Sound and animation are optional cues.
- Keep decorative motion clear of controls. Respect reduced motion and sound preferences. Essential status stays legible in darkness and at increased text sizes.

## 2. Main buttons · touch behaviour

**Confirmed** — Keep the seven labels, order, common button type and availability in section 1. No action or message depends on a pointer. Keep the existing visual style until the styling review.

**Proposal for review** — Make each control feel like a stone switch. Give it one clear label. Let the dungeon notice above the buttons carry the joke. It stays readable without touching anything. No subtitles, tooltips or extra transition screens.

| Player action | Proposed response |
| --- | --- |
| Opens the menu | All labels are readable immediately. Unavailable actions are dimmed. |
| Touches an enabled button | The face and label sink together by two pixels. The target stays fixed. |
| Slides off or starts scrolling | The face returns to rest. No action fires and no confirmation sound plays. |
| Releases on the button | One stone click and one action. Begin immediately, even if the animation is still finishing. |
| Taps an inactive button | No movement, sound or navigation. |
| Taps repeatedly during a transition | Complete only the first action. |

Keep a visible focus outline for keyboard users. Provide accessible labels and disabled states. With reduced motion enabled, change the shading instead of moving the face.

### Continue and saved progress

Centre **Continue** on the button. Keep the room number and HP on the board. Disable Continue when there is no run to resume and show “No saved run”. Keep save errors visible, including “Unsaved” when a run can only be resumed in memory.

**Start New Run** and **Restart Run** deal a new room immediately. Ask before proceeding only if the existing save is unreadable or local storage is unavailable.

### Destination transitions

Use one physical press and one sound cue, followed by the destination’s own transition. Begin the action immediately. Keep motion brief and support reduced motion. Disabled buttons remain silent and still. Proposed motifs follow.

| Destination | Transition idea |
| --- | --- |
| Start New Run | Dungeon gates open |
| Continue | A dusty book opens |
| How to Play | A scroll unrolls |
| Records | A heavy ledger lands on a desk |
| Daily Misfortune | A calendar page tears away |
| Settings | Small mechanical gears turn |
| Admin Settings | A suspiciously complicated lock disengages |

### Procedural button artwork

Give each slab its own chipped silhouette, carved bevels and contact shadow. Keep the centres quiet, labels aligned and hit areas identical. Avoid straight border lines and square corner decorations. Use live text on a golden sandstone face for enabled buttons, muted stone for unavailable actions and red stone for destructive actions. Generate the material at runtime without image assets.

## 3. Additional destinations

### How to Play

A short interactive tutorial using actual cards. Practise fighting monsters, equipping weapons and drinking potions without changing statistics or saved progress. Explain the rules plainly.

> The rules are quite simple. This has historically been of little comfort.

### Records

One main menu entry opens three destinations once implemented.

#### The Archive

Collect encountered monsters, weapons and consumables. Show discoveries in full colour and unknown cards as silhouettes. Tap a card to inspect its illustration, flavour text, encounters, victories and deaths where applicable.

> **Unknown**  
> You have yet to make each other's acquaintance.

#### The Graveyard

Display previous runs as individual tombstones. Tap one to reveal equipment, final encounter, statistics and cause of death.

```text
         HERE LIES ADVENTURER #47

              Room 11
           Killed by a Rat
           Survived 4m 32s

      “There were warning signs.”
```

#### Statistics

> An unnecessarily detailed account of what went wrong.

Consider most frequent cause of death, most trusted weapon, rooms fled, unnecessary potions consumed, damage taken from Rats, consecutive poor decisions, longest survival and most embarrassing death. Define how each is measured before presenting it as a statistic. Keep playful commentary separate from factual records.

### Daily Misfortune

Offer a daily challenge with the same shuffled dungeon for everyone. Agree on the reset time and how to reproduce a shuffle before implementation.

> Today's dungeon has been independently verified as unpleasant.

## 4. A living main menu

### Random monster appearances

Choose a background monster when the menu opens. Keep motion subtle, infrequent and clear of the buttons.

| Monster | Possible behaviour |
| --- | --- |
| Rat | Cautiously emerges from behind Start New Run. |
| Goblin | Picks his nose while waiting. |
| Skeleton | Removes his arm to scratch his back. |
| Slime | Slowly slides down the side of the screen. |
| Cyclops | Blinks considerably less often than expected. |
| Imp | Attempts to straighten a crooked sign. |
| Ancient Dragon | Sleeps behind the menu, occasionally exhaling smoke. |

### Idle behaviour

| Time without interaction | Proposed event |
| --- | --- |
| 10 seconds | The monster looks towards the player. |
| 20 seconds | It shifts its weight. |
| 35 seconds | It yawns. |
| 60 seconds | A line appears in the notice area. |
| 90 seconds | It sits down. |
| 120 seconds | A second monster arrives to investigate the delay. |

Reset on interaction and pause while the menu is hidden. Adapt actions to the creature. A Slime has limited seating requirements.

- Take your time. Death certainly will.
- We appreciate your reluctance.
- The dungeon is beginning to take this personally.
- Several monsters have now gone on their lunch break.
- Your survival time is already quite impressive.

## 5. Rotating dungeon notices

Show a random notice beneath the title on arrival. Tapping the notice asks for another. Use a small visible refresh symbol with an accessible “Next notice” label. Keep the first notice readable without interaction. No modal or interruption.

1. Management would like to remind visitors that screaming attracts additional management.
2. Please leave all valuables on your person. Collection arrangements have been made.
3. The dungeon accepts no responsibility for missing limbs.
4. All complaints must be submitted in person following your death.
5. Today's estimated survival time has been revised downwards.
6. Please refrain from feeding the monsters. They are quite capable of doing it themselves.
7. Emergency exits are provided for decorative purposes.
8. The dragon has requested that visitors arrive individually.
9. Lost property is generally still attached to its owner.
10. Visitors are advised to familiarise themselves with the nearest priest.

## 6. Start New Run transition

1. The sandstone button depresses.
2. A heavy mechanical click sounds.
3. The hanging menu sign retracts upwards.
4. The dungeon gate opens.
5. The camera moves gently into darkness.
6. Four cards are dealt onto the playing surface.

Aim for about one second when ready. Allow a tap to skip the animation and a reduced-motion alternative. Start only one run. If loading takes long enough, show a clear progress message with an optional aside.

> Your absence has been noted in advance.

## 7. Optional discoveries

- **Tap the title.** A small piece of stone breaks off the lettering. Repeated taps reveal “Structural integrity was never our strongest feature.” Repair the title on the next visit.
- **Tap the monster.** Rat retreats, Goblin looks offended, Skeleton waves, Slime absorbs the interaction and Dragon opens one eye.
- **Tap the version repeatedly.** Open a small development panel headed Mostly Fatal with “Known issues include mortality.” A future public release could consider this as another route to Admin Settings. Preserve the visible button for now.
- **Tap the torch.** The room darkens and several pairs of glowing eyes appear. “That was providing a service.” Tap again to relight it. Keep controls readable throughout.

These discoveries are optional. No essential feature depends on finding a hidden gesture.

## 8. Sound design

| Event | Sound |
| --- | --- |
| Menu ambience | Distant dungeon activity, dripping water and a low fire |
| Confirmed press | Heavy sandstone click |
| Start New Run | Chains, gate mechanism and a distant growl |
| Continue | A book reopening |
| Settings | Small mechanical gears |
| Graveyard | A single subdued bell |
| Archive | Parchment turning |
| Extended inactivity | An occasional cough from somewhere in the dungeon |

Occasionally, something crashes in the distance. Nobody acknowledges it.

Avoid stacking multiple loud sounds for one tap. Play the action cue only when the action actually fires. A cancelled touch should never sound like confirmation.

## 9. Context-aware welcomes

Use a curated library of approved lines selected by actual run history. No live AI service is needed. Prefer a relevant welcome in the same notice area on arrival. Fall back to an ordinary notice when the necessary history is unavailable. Keep saved-run facts and recovery instructions visible independently.

| Previous event | Candidate welcome |
| --- | --- |
| First launch | Welcome. Your optimism is refreshing. |
| First death | That was the introductory death. |
| Killed by a Rat | We've spoken to the Rat. He stands by his decision. |
| Killed by a Dragon | In fairness, it was a dragon. |
| Died with full-strength equipment | An impressive collection of unused opportunities. |
| Five consecutive deaths | We're beginning to recognise you. |
| Ten consecutive deaths | We've arranged a more permanent locker. |
| Returned after a week | Several monsters had assumed the worst. |
| Won a run | Management is reviewing the incident. |
| Won several runs | The dungeon has requested a meeting. |

## 10. Proposed implementation order

1. Illustrated dungeon background and branded title
2. Sandstone buttons and interaction animations
3. Rotating dungeon notices
4. Continue a saved run
5. Random background monster
6. Context-aware welcome messages
7. Start New Run transition
8. How to Play
9. The Graveyard and Statistics
10. The Archive
11. Idle animations and Easter eggs
12. Daily Misfortune

## Joint review

The button grouping and common style are settled. Review the hanging sign placement next.
