# Mostly Fatal

*An Entirely Avoidable Adventure*

This standalone dungeon card game uses Flutter 3.50.3 and Flame. The playable board and Card Builder use the same 44 illustrated cards. The [living rulebook](../docs/gameplay-rulebook.md) describes the room rules, worked examples, three endings and scoring assumptions.

## Run locally

From this directory, select Flutter 3.50.3. The local installation on this Mac can be selected for the current terminal session with the first command below.

```sh
export PATH="$PWD/../.sdk/flutter/bin:$PATH"
flutter pub get
flutter run -d chrome
```

For mobile, start a simulator or emulator and use `flutter run`. Run `flutter analyze` and `flutter test` to check the game.

## Play a run

On web, the game opens at the main menu. Choose **Continue** to resume a saved run. **Start New Run** immediately replaces an unfinished run and shuffles all 44 cards. **How to Play** offers two practice rooms with the rulebook opening. Practice uses the live board and leaves the saved run untouched.

- Drag a room card anywhere along the bottom of the table. Equip a weapon, use a heart card or fight a monster barehanded. Even over the equipped weapon, a monster takes its full toll and leaves the weapon limit unchanged.
- Drag a weapon from the room onto a monster to equip and attack in two moves. Drag an equipped weapon onto a monster for one move. The first fight can be against any monster. Each later opponent must be weaker than the last one the weapon defeated.
- The first heart card per room can heal. Further heart cards cost a move without restoring HP.
- Hold over a target to check damage and cost. Drop away from a target to cancel. Tap a card to flip it over. Swipe left, right or up to return it, or swipe down to play a room card.
- Use Tab to focus a card and Enter or Space to flip it. Down plays a room card. With a weapon flipped, press 1 to 4 to attack the monster in that position, in reading order. Escape, left, right or up returns the card.
- Resolve three cards. The fourth carries over. Before your first move, tap or flick the red **Flee** chip on the draw pile to skip a room. A tap flips it high into the middle of the cards. The chip follows the direction of your flick, turning once, twice or three times in a single arc depending on how far you drag it. The chip appears only when you can flee. You cannot flee twice in succession. Resolve both cards in the last room.
- The three white lines in the top right open the game menu.

A single local checkpoint records the shuffled deck and accepted moves. Continue replays those moves through the same rules to restore an unfinished run. A completed run clears its checkpoint. If storage fails, the in-memory position stays playable and the board offers a retry.

## Card and chip sounds

Choose **Settings → Sound → Card and chip sounds** to mute both in runs and practice. The choice is saved on this device.

Each new card uses one of four takes of **Dealer’s flick**. A card carried over to the next room stays silent.

Lifting a card to drag or inspect it plays one soft flick. Putting it back and taking it at the bottom use the same landing sound. A weapon hitting a monster makes a sharper snap. An invalid target gives a short warning, followed by the usual landing as the card returns. Each of these four sounds has four variations. All four play before the set reshuffles, with no immediate repeats.

Tap or flick **Flee** to hear **Red clay** as the chip leaves your hand and lands. A tap lands after 520 ms. A flick lands after 300, 455 or 610 ms, depending on how far you drag it. Holding the chip or cancelling a drag is silent. Once the chip settles, **Old parchment** accompanies the cards sliding back under the pile. With reduced motion, fleeing plays one immediate clack, one slide and one deal.

The card mixes use CC0 recordings by Daniel Tue ([Card Slide](https://myfreesounds.com/sounds/studio-card-slide) and [Deal Tap](https://myfreesounds.com/sounds/studio-deal-tap)), [KevinHilt](https://freesound.org/people/KevinHilt/sounds/196541/), [Vrymaa](https://freesound.org/people/Vrymaa/sounds/734631/) and [Kenney’s Casino Audio](https://cc0-sounds.exi.software/collection/kenney_casinoaudio/). Red clay combines Kenney’s chip recordings with wooden pieces from [taure](https://freesound.org/people/taure/sounds/555190/). The table, warning and chip sounds also use synthesised resonance. All 26 clips are bundled for offline playback.

## Gameplay verification

Run `flutter test --no-pub test/dungeon` locally and add `--platform chrome` for browser tests. The suite covers full-deck drag runs, defeat, checkpoint replay, invalid input, interrupted saves and practice. The randomised tests check rules and termination.

The [Classic gameplay review](../docs/simulation/findings.md) covers seven play styles on the same 10,000 deals. Open the [interactive report](../docs/simulation/baseline/report.html) locally to inspect rooms and replays. Run `dart tool/simulate.dart run --size=quick` for a fresh comparison sample and `flutter test --no-pub test/simulation` for the simulator tests. The [reproduction guide](../docs/simulation/README.md) explains how to compare a change with the frozen [100% reference](../specs/202612181949-mostly-fatal-balance-formula-and-100-baseline.md).

To rebuild the Flee chip after changing its artwork, install `cwebp` and run `flutter test --no-pub tool/bake_flee_chip.dart`. The game loads both faces, the rim and the shadows together before the first deal.

## Game defaults

Mobile shows the launch message at 0.35 seconds per word, then resumes the current local run or starts a new one because **Developer mode** is on. Turn it off in **Admin Settings → Debug** to start at the main menu next time. The game menu holds the Test Console and optional QA focus message so diagnostic text stays clear of the cards. QA focus starts off.

Choose **Admin Settings** from the main menu or game menu to open **Config**. Select **Card Builder** to preview and adjust cards.

Card Builder opens Health first with the Assets and Overlays menus hidden. It previews a random card from the opening gallery with all layers visible. The nine Health items run from Apple to Dragon Heart in power order. Tap the selected item again to hide its artwork while keeping its heart, power and lettering. Each saved choice overrides just that setting on later launches.

Under **Backgrounds**, select **primary** for bare paving above a black base, **enemy-default** for the sandstone slab or **health-default** and **weapons-default** for the open chest. In **Flags and Borders**, tap a set to apply it or tap it again to remove it. Selecting a new illustration restores its matching background and frame.

**Board floor** starts on **Dungeon stone**. Choose **Admin Settings → Config → Board floor** to switch between the overhead stone paving and the **Walnut table**. The choice is saved locally and applies to runs, practice and results. Changing it leaves your cards and progress alone.

## Stone menu benchmark

Use **Admin Settings → Button Builder → Dynamic slabs** to compare the same interactions. The game starts with this switch off and seed **737861** locked unless you have saved other settings. The seed and control name select artwork from one pre-rendered sheet. Pressing, resizing and opening menus use the sheet directly. Turn off **Lock seed** to roll a different pattern. Carving edits are saved and take effect when you turn on **Dynamic slabs**.

With the switch on, the game carves each slab when it needs repainting. Unlocked buttons get fresh patterns after a tap and newly opened panels get fresh patterns too. **Lock seed** keeps the pattern reproducible while still exercising live generation. The switch and seed lock are independent and survive a restart.

Run this separately on macOS or Linux with the machine otherwise quiet.

```sh
flutter test --no-pub -r expanded test/performance/stone_benchmark.dart
```

The test runs both modes with a fixed seed for three buttons and an obsidian frame. After warming up, it runs three rounds each of unchanged frames, alternating presses and releases, and changes to edge irregularity. It checks which surfaces repaint and counts image references and procedural draws separately. Any live generation in pre-rendered mode fails the test. Timing and memory figures are observations, with no hardware-dependent pass threshold.

Each run prints results and appends a JSON record to `build/benchmarks/stone.jsonl`. Compare the median CPU time per frame across rounds on the same host and SDK. CPU covers the Flutter test process through the paint stage, including gesture simulation. Resident memory (RSS) covers the whole test process and is sampled every ten frames. These measurements exclude GPU rendering and do not predict release frame rates or isolate the memory used by a single button. Copy the log before running `flutter clean` to retain earlier results.

After changing the stone design, run `flutter test --no-pub tool/bake_slabs.dart` to rebuild the shared sheet with the game's painter. This step runs outside the app.

## Optional services

The game runs without the Pi bridge. The original checkout did not have the bridge initialized. The helper accepts `PI_BRIDGE_DIR` pointing to a separate pi-bridge checkout. The referenced harness revision is `33fdcb0693f2c4f2440e27e878e55f358969d753`.

The inherited deployment notes describe a possible setup. No Mostly Fatal remote, server, or domain has been provisioned or verified.
