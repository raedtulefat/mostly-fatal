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

On web, close Admin Settings by tapping the backdrop or pressing Escape. Choose **How to Play** for two practice rooms with the rulebook opening. Practice uses the live board and leaves the saved run untouched. **Start New Run** shuffles all 44 cards.

- Drag a weapon onto a monster to equip and attack in two moves, or put it in the weapon slot for one. A new weapon replaces the previous one and resets the limit.
- Drag an equipped weapon onto a weaker monster, or the monster onto the weapon. The first attack with a fresh weapon can target any monster. Drag a monster to Bare hands to take full damage and keep the weapon limit.
- Drag a heart card to Health. The first one per room can heal. Further heart cards cost a move without restoring HP.
- Hold over a target to check damage and cost. Drop outside a valid target to cancel. Tap a card to inspect the artwork and choose an action. Tab, Enter, Space and Escape support keyboard play.
- Resolve three cards. The fourth carries over. Flee only before the first move and never twice in succession. Resolve both cards in the last room.

A single local checkpoint records the shuffled deck and accepted moves. Continue replays those moves through the same rules to restore an unfinished run. A completed run clears its checkpoint. If storage fails, the in-memory position stays playable and the board offers a retry.

## Gameplay verification

Run `flutter test --no-pub test/dungeon` locally and add `--platform chrome` for browser tests. The suite covers full-deck drag runs, defeat, checkpoint replay, invalid input, interrupted saves and practice. The randomised tests check rules and termination. The [balance benchmark](../specs/202612181949-mostly-fatal-balance-formula-and-100-baseline.md) remains deferred.

## Game defaults

Web opens Card Builder. Mobile shows the launch message at 0.35 seconds per word, then resumes the current local run or starts a new one because **Developer mode** is on. Turn it off in **Admin Settings → Debug** to start at the main menu next time. The game menu holds the Test Console and optional QA focus message so diagnostic text stays clear of the cards. QA focus starts off.

Card Builder opens Health first with the Assets and Overlays menus hidden. It previews a random card from the opening gallery with all layers visible. The nine Health items run from Apple to Dragon Heart in power order. Tap the selected item again to hide its artwork while keeping its heart, power and lettering. Each saved choice overrides just that setting on later launches.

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
