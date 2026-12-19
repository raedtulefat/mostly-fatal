# Agent Reference

This file outlines the standing directives and development guidelines for agents collaborating on the Mostly Fatal project.

## Immediate Directives
- IMPORTANT: For prompts that are questions/explanations about the codebase, keep responses brief (max 5 bullets); for prompts that are tasks to make changes, prioritize implementing the change (patch + verification) over brevity.
- add to agent
- don't check notes/next prompt.md file
- keep the shell minimal; do not add world/tile systems unless explicitly requested
- For every file change, increment only the rightmost digit of the `version` value in `assets/version.json` by 1 and keep `build/web/version.json` in sync so all platforms show the same version; never change the other digits or fields.

## Repository Guidelines

### Project Structure & Module Organization
- Entry points live in `lib/main.dart` and `lib/menus/menu_overlay.dart`; `lib/game.dart` wires the core components.
- Core runtime lives under `lib/game/internal/`; shared UI lives in `lib/menus/` and `lib/ui/`.
- If you add assets later, keep them under `assets/` and list them in `pubspec.yaml`.
- Tests live under `test/` when reintroduced.

### Build, Test, and Development Commands
- `flutter pub get` after editing `pubspec.yaml` or upgrading Flutter.
- `tool/flutter_run_offline.sh -d chrome` (or another device id) launches the shell app; it prefers cached packages, falls back to online `flutter pub get`, then feeds `flutter run --no-pub` when offline.
- `flutter test` exercises widget/unit suites; add `--coverage` if you are tracking metrics locally.
- `dart analyze` (alias `flutter analyze`) enforces static checks; fix warnings before opening a PR.

### Coding Style & Naming Conventions
- Follow Dart defaults: two-space indentation, trailing commas, and prefer `final` for locals.
- Use `PascalCase` for types, `camelCase` for members, and `snake_case.dart` for files; prefix private symbols with `_`.
- Format with `dart format lib test` before committing; avoid editing generated files like `lib/generated_plugin_registrant.dart`.
- Keep Flame components small; share behavior via mixins or helpers in `lib/game/`.

### Testing Guidelines
- Organize tests with `group()` names that mirror features (e.g., `group('Player movement', ...)`).
- Mock Flame dependencies when possible to keep tests fast; prefer widget tests for UI overlays.
- Run `flutter test` before every push; add or update tests alongside gameplay changes.
- Capture manual playtesting notes in the PR when behavior cannot be automated.

### Commit & Pull Request Guidelines
- Write imperative, descriptive commit titles (e.g., "Improve keyboard movement handling"); keep scope focused.
- Detail context and follow-up in the commit body when refactors span multiple files.
- PRs include summary, verification steps (`flutter test`, manual run), and linked issue references.
- Attach screenshots or short clips when UI/gameplay visuals change, and mention any new assets or config toggles introduced.

### Commit Message Handling (IMPORTANT FOR AGENTS)

The agent must treat `commit_message.md` as an accumulating, pre-commit changelog that is finalized only when `lets-commit` is run.

IMPORTANT: `commit_message.md` is a local, gitignored scratch file. It may be stale at any time. NEVER DELETE IT.

Follow these rules exactly:

1. Read and understand the entire existing contents of `commit_message.md` before making any change.
   - Always assume the file may be stale.
   - Validate accuracy against the CURRENT working tree only.
   - If earlier blocks no longer match the code (reverted, reset, or changed direction), remove or edit those blocks.
   - If uncertain whether a block still applies, DELETE it.
   - Check duplication: if the change you are making is already represented, do NOT add a new block. Modify the existing block instead.

2. Structure of `commit_message.md` is mandatory and must always be preserved:
   - Line 1: a single summary line starting with `Added` that lists concise summaries of ALL block titles, comma-separated.
     - Example:
       `Added QA focus banner defaults, map zoom and pan support`
   - A blank line
   - Then one or more blocks, separated by `---`

3. Each block represents ONE feature or fix and must follow this format:

   <Imperative block title>

   - Bullet describing change
   - Bullet describing change

4. When adding a new feature or fix:
   - Append a new block after `---`
   - Do not disturb unrelated blocks
   - Use a clear, imperative block title

5. After adding or modifying a block:
   - Update the FIRST LINE summary so it accurately reflects ALL current block titles
   - Avoid duplication in the summary
   - Keep the summary concise and human-readable

6. The agent must NEVER clear `commit_message.md`.
   - Clearing happens only via `lets-commit` after a successful push.
   - If `commit_message.md` is empty, this explicitly means a fresh commit context.
   - The agent must NOT attempt to reconstruct or reuse previous commit messages from memory or earlier prompts.

This workflow ensures the commit message always reflects the current codebase and prevents stale or cancelled work from leaking into commits.

### Assets & Configuration
- Register new assets in the `assets:` block of `pubspec.yaml` and rerun `flutter pub get`.
- Preload sprites or other assets before use so rendering stays deterministic.
- Store reusable tuning constants in a central module (e.g., `lib/game.dart`) to avoid scattering magic numbers.
- Keep asset filenames lowercase with underscores, and group related assets under `assets/`.

### Rendering & Performance Strategies

- Keep the shell renderer simple and predictable; avoid per-frame allocations inside `render`.
- Reuse `Paint` instances and cache layout calculations where possible.
- Prefer small, focused components and shared helpers over monolithic classes.
- Preload assets before gameplay screens so frame pacing stays smooth.

### Prompt Workflow Expectations
- After responding to any prompt, update the in-game Test Console ("test hub") with the current validation focus so playtesters know what to exercise.
- Refresh the AI prompt dialogue banner each prompt with a concise reminder of the behavior or scenario that needs to be tested.
