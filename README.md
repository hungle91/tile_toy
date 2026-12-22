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

### Signed Android build

```
flutter build appbundle --release --flavor prod
```

The signed AAB is `build/app/outputs/bundle/prodRelease/app-prodRelease.aab`. Check its signature with `keytool -printcert -jarfile <aab>`: it must not say `Android Debug`.

Release builds are signed with the keystore named in `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`). That file and the `.jks` keystore are git-ignored and never committed. Without `key.properties` Gradle falls back to the debug key, which Google Play rejects.

Where the keys are kept:

- Keystore (`.jks`): `C:/Users/hunglv/tile_toy-keystore.jks` on the Windows machine
- Passwords: Bitwarden (keystore and key passwords)
- Backup copy: Google Drive

## Test

```
flutter analyze
flutter test
cd packages/puzzle_core && dart test
```

## Analytics and crash reports

Firebase Analytics and Crashlytics, behind `AnalyticsService` (`lib/core/analytics/`). Events and parameters are the spec's Analytics events table; no event carries a Photo's name, path or contents, and no user id is set.

Dev and prod are two Android apps of one Firebase project. Each flavor reads its own `android/app/src/<flavor>/google-services.json`, which holds public identifiers, not secrets. The Gradle build fails without them. iOS has no flavors yet, so its `GoogleService-Info.plist` per flavor and the Crashlytics dSYM upload come with issue #79.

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

`website/` is the site at `https://tiletoy.xocami.com`: the home page with a board to try the game, the Privacy Policy and the Terms of Use, in every language of `tool/website/strings/`. It has no build step: Cloudflare Pages serves the folder as it is committed.

- Home: `/` (English), `/vi/` (Vietnamese).
- Privacy Policy: `/privacy/`, `/privacy/vi/`.
- Terms of Use: `/terms/`, `/terms/vi/`.

- The documents as markdown, for the app: `/legal/privacy-policy/<language>.md`, `/legal/terms-of-use/<language>.md`.

The app draws the Privacy Policy and the Terms of Use itself (`LegalPage`). It shows the copy it kept from last time, or the one built from `docs/legal` (an asset), then fetches `/legal/<document>/<language>.md` with the ETag of its copy and shows the newer text if there is one (`LegalLoader`). So an edit to `docs/legal` reaches released apps once the site is rebuilt and published; a new app build only refreshes the built-in fallback. Forget the rebuild and both the site and the app keep the old text.

Earlier versions of the app opened `/privacy/?language=<locale>` and `/terms/?language=<locale>` in the browser. A script on every English page sends `language` (or `lang`, `locale`; `vi`, `vi-VN` and `VI` all match) on to the translation when the site has one, and stays in English otherwise. Keep these URLs and the `/legal/` files working: released apps depend on them.

### Building

The pages, `sitemap.xml`, `robots.txt`, `404.html` and `assets/core.js` are generated. After editing `tool/website/`, `docs/legal` or `packages/puzzle_core`, run this from the repository root and commit the result:

```
dart run tool/build_website.dart
```

`flutter test` fails while the committed pages differ from their sources (`test/website_test.dart`). It does not check `assets/core.js`, the game rules compiled from `tool/website/core.dart`, because the compiled output changes with the Dart SDK.

- `tool/website/home.html`: the home page body, with `{{key}}` placeholders filled from `tool/website/strings/<language>.json`. A missing key stops the build.
- `tool/build_website.dart`: the page frame, the language script, and `_storeUrls`. While a store URL is empty its button reads Coming soon.
- `website/assets/site.css`, `website/assets/play.js` (the board) and `website/assets/home.js` (the features beside one phone, blocks rising into view) are written by hand. The CSS takes its values from `docs/design/tokens.json`; the board follows `lib/features/board/` and `lib/features/shell/`.

To add a language, add `tool/website/strings/<code>.json` (every key of `en.json` but `notFound*`, which only the English 404 page uses), `docs/legal/privacy-policy/<code>.md` and `docs/legal/terms-of-use/<code>.md`, then build. Screenshots in `website/assets/img/screens/<code>/` are optional; the English ones are used otherwise. The fonts cover Latin and Vietnamese; other scripts use the system font.

### Assets

Made once from the app's files with ImageMagick and fontTools (Git Bash, repository root). Redo the matching step when a source changes.

```
# Screenshots: 02-home 03-journey 04-daily 07-album 08-crop, for en (from en-US) and vi
magick docs/store/screens/en-US/02-home.png -resize 400x -quality 80 website/assets/img/screens/en/02-home-400.webp
magick docs/store/screens/en-US/02-home.png -resize 800x -quality 80 website/assets/img/screens/en/02-home-800.webp

# Fonts: Medium, SemiBold and Bold, Latin and Vietnamese only
python -m fontTools.subset assets/fonts/Baloo2-Bold.ttf --flavor=woff2 --layout-features='*' \
  --unicodes='U+0000-00FF,U+0102-0103,U+0110-0111,U+0128-0129,U+0168-0169,U+01A0-01A1,U+01AF-01B0,U+0300-0301,U+0303-0304,U+0308-0309,U+0323,U+0329,U+1EA0-1EF9,U+2000-206F,U+20AB,U+2190-2193,U+2212' \
  --output-file=website/assets/fonts/baloo2-bold.woff2

# Pictures to try: journey_01 09 17 25 33, copied as they are, plus a thumbnail
magick assets/images/journey/journey_01.webp -resize 112x112 -quality 80 website/assets/pictures/journey_01-thumb.webp

# Feature icons: journey daily photos toybox star
magick assets/images/2.0x/icon_journey.png -quality 90 website/assets/img/icons/journey.webp

# Logo, cut to its frame, at 560 and 96 px
magick assets/images/logo_tile_toy.png -crop 680x679+172+173 +repage -resize 560x -quality 88 website/assets/img/logo.webp

# Icons from the app icon
I=ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png
magick $I -resize 180x180 website/assets/img/apple-touch-icon.png   # also 192x192 as icon-192.png
magick $I -define icon:auto-resize=48,32,16 website/favicon.ico

# Link preview image, 1200x630
magick -size 1200x630 xc:'#F4EBD6' \( assets/images/logo_tile_toy.png -crop 680x679+172+173 +repage -resize 460x \) -geometry +100+85 -composite \
  \( assets/images/journey/journey_17.webp -resize 440x440 \( +clone -alpha extract -fill black -colorize 100 -fill white -draw "roundrectangle 0,0,439,439,28,28" \) -alpha off -compose CopyOpacity -composite \) \
  -compose Over -geometry +660+95 -composite -quality 85 website/assets/img/og.jpg
```

The sounds in `website/assets/sounds/` are copies of `assets/sounds/` (`click_1` to `click_5`, `clack`, `stuck`, `snap`).

To look at the site locally, serve the folder, since the pages use paths from the site root:

```
python -m http.server 8766 --directory website
```

Cloudflare Pages settings: connect the GitHub repository, production branch `main`, framework preset None, no build command, build output directory `website`, custom domain `tiletoy.xocami.com`. DNS needs a CNAME from `tiletoy` to the project's `<project>.pages.dev`; Cloudflare adds it itself when `xocami.com` is on Cloudflare. Every push to `main` deploys.

The site is live. The Privacy Policy describes iOS as it will be after #61 (Firebase off before consent), so no iOS build ships before #61 is closed.

Cloudflare's Email Address Obfuscation (Scrape Shield) replaces `support@xocami.com` with a script-decoded link on the live pages; without JavaScript the address shows as "[email protected]". Turn it off for the zone to serve the pages exactly as committed.

The Shuffle is frozen. If a golden vector in `packages/puzzle_core/test/shuffle_test.dart` fails, read [ADR 0001](docs/adr/0001-32-bit-prng-and-frozen-shuffle.md) before changing anything.
