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
| `website/` | The public site at `tiletoy.xocami.com`, served as is by Cloudflare Pages |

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

## Analytics and crash reports

Firebase Analytics and Crashlytics, behind `AnalyticsService` (`lib/core/analytics/`). Events and parameters are the spec's Analytics events table; no event carries a Photo's name, path or contents, and no user id is set.

Dev and prod are two Android apps of one Firebase project. Each flavor reads its own `android/app/src/<flavor>/google-services.json`, which holds public identifiers, not secrets. The Gradle build fails without them. iOS has no flavors yet, so its `GoogleService-Info.plist` per flavor and the Crashlytics dSYM upload come with issue #39.

**Consent.** Nothing is collected before the player's consent allows it:

- The manifest starts Analytics, Crashlytics and Advertising ID collection disabled.
- `AdsService.consent` comes from `AdPlatform.analyticsAllowed`, not from `canRequestAds`, which is also true after the player refuses. Where GDPR does not apply (`IABTCF_gdprApplies` is not 1), it is true once UMP says ads may be requested. Where it applies, the TCF purpose consents (`IABTCF_PurposeConsents`) must also grant purposes 1, 8 and 10 (`lib/core/monetization/tcf_consent.dart` says why). The native channel `tile_toy/consent` (`MainActivity.kt`, `AppDelegate.swift`) reads those keys. It stays false while the check runs, if it fails, or if the keys cannot be read, until the next launch or a new choice in Settings › "Ad privacy choices". Events logged meanwhile are dropped, not kept (`ConsentGatedAnalytics`).
- The Firebase docs do not say that UMP passes its result to Analytics itself, so `FirebaseAnalyticsService.setConsent` does it: it sets `analytics_storage` to the result and the three `ad_*` consents to denied, then turns collection on or off. Consent mode alone would still send cookieless pings, so collection is what it switches.
- Firebase starts before UMP, as the AdMob consent-mode guide requires. If it does not start, the app runs with a no-op service.
- Settings → Privacy options reopens the UMP form; analytics follows the new choice at once. Crashlytics only stops from the next launch (its documented behavior). Crash data kept while it was off is sent once it is turned on.
- Crashlytics is on only in release builds. Debug builds send events (to the dev app) but no crash reports.

Known limits: `hints_used` and `undos` count from 0 again for a Game restored from the save, so they undercount it; `share_result` means the share sheet opened, not that the player shared; an app killed mid-Game logs no `level_quit`; `streak_lost` is logged when the save first brings the Streak up to date, so it is dropped if that happens before consent is known. Left out for now: `challenge_end` (1.1) and the `variant` parameter, which has no source yet.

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

## Website

`website/` is the site at `https://tiletoy.xocami.com`. It has no build step: Cloudflare Pages serves the folder as it is committed.

- Privacy Policy: `/privacy/` (English), `/privacy/vi/` (Vietnamese).
- Terms of Use: `/terms/` (English), `/terms/vi/` (Vietnamese).

These four pages are generated from `docs/legal`. After editing a file there, run this from the repository root and commit the result:

```
dart run tool/build_legal_pages.dart
```

`flutter test` fails while the committed pages differ from `docs/legal` (`test/legal_pages_test.dart`).

Cloudflare Pages settings: connect the GitHub repository, production branch `main`, framework preset None, no build command, build output directory `website`, custom domain `tiletoy.xocami.com`. DNS needs a CNAME from `tiletoy` to the project's `<project>.pages.dev`; Cloudflare adds it itself when `xocami.com` is on Cloudflare. Every push to `main` deploys.

The site is live. The Privacy Policy describes iOS as it will be after #61 (Firebase off before consent), so no iOS build ships before #61 is closed.

Cloudflare's Email Address Obfuscation (Scrape Shield) replaces `support@xocami.com` with a script-decoded link on the live pages; without JavaScript the address shows as "[email protected]". Turn it off for the zone to serve the pages exactly as committed.

The Shuffle is frozen. If a golden vector in `packages/puzzle_core/test/shuffle_test.dart` fails, read [ADR 0001](docs/adr/0001-32-bit-prng-and-frozen-shuffle.md) before changing anything.
