# Tile Toy: Sliding Puzzle

A sliding tile game styled as the plastic sliding tile toy, for Android and iOS.

- Product spec: [docs/tile-toy-spec.md](docs/tile-toy-spec.md)
- Design system: [docs/design/design-system.md](docs/design/design-system.md), values in [docs/design/tokens.json](docs/design/tokens.json), and a downloaded visual preview in [docs/design/Tile Toy design system/](docs/design/Tile%20Toy%20design%20system/README.md)
- Domain terms: [GLOSSARY.md](GLOSSARY.md)
- Decisions: [docs/adr/](docs/adr/)

## Layout

| Path | Contents |
| --- | --- |
| `packages/puzzle_core/` | Pure Dart: board, Mulberry32 and FNV-1a, the frozen Shuffle, Game with undo and JSON |
| `lib/app/` | Composition root pieces: app, router, tab bar frame, theme typed from the tokens |
| `lib/core/widgets/` | Raised button, card, icon button, counter, tab bar |
| `lib/features/board/` | `BoardView`: tiles cut from an image, tap, drag and swipe |
| `lib/features/shell/` | The plastic shell and its six colors |
| `lib/features/game/` | Game controller and clock, Game screen, Results screen |
| `lib/features/home/` | Home |
| `lib/l10n/` | English and Vietnamese strings (ARB) |

## Run

The Android app has two flavors, `dev` (`com.xocami.tiletoy.dev`) and `prod` (`com.xocami.tiletoy`).

```
flutter run --flavor dev
flutter build apk --debug --flavor dev
```

## Test

```
flutter analyze
flutter test
cd packages/puzzle_core && dart test
```

## Backup

The OS backup holds only `save.json` and `save.json.bak` (progress, settings, Full Version). Photos in My Collection stay on the device, and a restore drops the ones whose file is missing. `flutter test` checks the Android rule files against `FileSaveService.backedUpFiles`; the rest is a manual check on a device.

Android, for both `com.xocami.tiletoy` and `com.xocami.tiletoy.dev`:

```
adb shell bmgr backupnow <package>
adb uninstall <package>
adb install <apk>
adb shell bmgr restore <package>
```

Expected: progress and the Full Version come back, My Collection has no Photos.

iOS: add a Photo, launch the app, and check that the `photos` folder in Application Support has `isExcludedFromBackup` set (it is set again at each launch).

The Shuffle is frozen. If a golden vector in `packages/puzzle_core/test/shuffle_test.dart` fails, read [ADR 0001](docs/adr/0001-32-bit-prng-and-frozen-shuffle.md) before changing anything.
