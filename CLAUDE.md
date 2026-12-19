# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Tile Toy: a sliding tile puzzle (the plastic sliding tile toy) in Flutter, for Android and iOS.

## Rules

- Communicate with the user in Vietnamese. Use another language only when the user requests it.
- All generated documents should be saved in the `docs/` folder. If you need to save them elsewhere, ask the user before saving.
- Limit comments in the code. Only include comments when necessary to explain something the code does not make clear on its own.

## Commands

```
flutter pub get
flutter analyze
flutter test                                  # app widget tests (test/)
flutter test test/board_view_test.dart        # one file
flutter test --plain-name "some test name"    # one test by name
cd packages/puzzle_core && dart analyze && dart test   # pure Dart core
cd packages/puzzle_core && dart test test/shuffle_test.dart
flutter run --flavor dev                      # Android flavors: dev (com.xocami.tiletoy.dev), prod
flutter build apk --debug --flavor dev
```

CI (`.github/workflows/test.yml`) runs `flutter analyze`, `flutter test`, then `dart analyze` and `dart test` inside `packages/puzzle_core`. Run both halves before calling work done.

Localization is generated (`generate: true`, `l10n.yaml`): edit `lib/l10n/app_en.arb` (template) and `app_vi.arb`; `lib/l10n/app_localizations*.dart` is generated and excluded from analysis.

## Architecture

Two packages:

- **`packages/puzzle_core/`**: pure Dart, no Flutter. Board rules (`BoardState`, a Slide moves one tile next to the empty space), `Game` (moves, undo, JSON), deterministic random (Mulberry32 + FNV-1a 32-bit), and the Shuffle. Planned to be portable to a backend that replays Daily Puzzle moves, so keep it Flutter-free and 32-bit-only.
- **App (`lib/`)**, organized by feature:
  - `lib/main.dart` is the composition root. Shared objects are built there and passed down through constructors. No state-management package: screens listen to `ChangeNotifier`/`ValueNotifier` (e.g. `GameController` wraps a `Game` plus its clock).
  - `lib/app/router.dart`: go_router. Five tabs live in a `StatefulShellRoute` (`TabScaffold`); `/game/:size` and `/results` sit outside it so the tab bar hides while playing. `/results` gets its `GameResult` via `state.extra` and redirects Home without one. Valid board sizes come from `AppConfig.shuffleMovesBySize` in `lib/core/config.dart`.
  - `lib/features/board/` cuts the picture into tiles and handles tap/drag/swipe; `features/shell/` paints the plastic shell; `features/game/` has the controller, Game and Results screens.
  - `lib/core/widgets/`: the only custom widgets (raised button, card, tab bar); everything else is Material themed from tokens.

## Rules that are easy to break

- **The Shuffle is frozen** ([ADR 0001](docs/adr/0001-32-bit-prng-and-frozen-shuffle.md), amended by [ADR 0002](docs/adr/0002-parking-slot-and-shuffle-version-2.md): version 2 is current, and version 1 was retired before any release). Any change to the PRNG, seed hash, move picking or reseed rule changes every shipped Puzzle. From the first release on, it needs a new `shuffleVersion` while old versions keep working. If a golden vector in `packages/puzzle_core/test/shuffle_test.dart` fails, read the ADR before touching anything. Never use `dart:math` `Random` for puzzle generation.
- **Imports**: app code imports `package:material_ui/material_ui.dart`, not `package:flutter/material.dart`. `app.dart` deliberately lists `AppLocalizations.delegate` + `GlobalMaterialLocalizations.delegates` instead of `AppLocalizations.localizationsDelegates`.
- **Design tokens**: `lib/app/theme/tokens.dart` is typed by hand from `docs/design/tokens.json`; no generator. Change a value in both. Widgets read `role`/`toy`/scale tokens, never `primitive`. Text scaling is capped (`AppLayout.textScaleMax`); phones lock to portrait, tablets rotate.
- **Vocabulary**: name things with the terms in [GLOSSARY.md](GLOSSARY.md) (Puzzle, Move, Slide, Shuffle, Level, Daily Puzzle, ...), in code, tests and issues.

## Docs

- Product spec (modes, planned modules like solver, progress, monetization): [docs/tile-toy-spec.md](docs/tile-toy-spec.md); "Technical architecture" section is the target module map.
- Design system: [docs/design/design-system.md](docs/design/design-system.md).
- Decisions: [docs/adr/](docs/adr/). Surface any change that contradicts an ADR explicitly.
- Store copy and privacy form drafts: [docs/store-listing/](docs/store-listing/README.md). Privacy Policy and Terms of Use: `docs/legal/{privacy-policy,terms-of-use}/{en,vi}.md`, `en.md` authoritative. When an SDK, permission, analytics event, Full Version perk or free limit changes, update `privacy-answers.md`, both policies and the listings together. After editing `docs/legal`, `tool/website/` or `packages/puzzle_core`, run `dart run tool/build_website.dart` and commit `website/` (a test fails otherwise, except for `website/assets/core.js`, which no test checks).
- Website (`website/`, README "Website"): the home page, legal pages and a board to try the game, built by `tool/build_website.dart` from `tool/website/` and `docs/legal`. The app fetches `/legal/<document>/<language>.md` and draws it (`lib/features/legal/`); older apps open `/privacy/?language=<locale>` and `/terms/?language=<locale>`. Keep all of them working, since released apps depend on them.
- Issues live on GitHub (`gh`); conventions and triage labels in [docs/agents/](docs/agents/).
