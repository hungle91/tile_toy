# Store images

One command renders the store screenshots of every language, from the real app screens:

```
flutter test tool/store_graphics
flutter test tool/store_graphics --dart-define=locales=vi
flutter test tool/store_graphics --dart-define=locales=en-US --plain-name "en-US phone 01-game-4x4"
```

It lives outside `test/`, so `flutter test` and CI do not run it. A full run takes about two minutes per language.

## What it makes

For each language and each device, eight images, plus one feature graphic per language for Google Play. All are PNG without alpha, which App Store Connect requires.

| Device | Store | Image | App laid out at |
|---|---|---|---|
| `phone` | Google Play phone | 1080 x 1920 | 1440 x 2560 at 3.5x |
| `iphone-6.9` | App Store, iPhone 6.9" | 1320 x 2868 | 1320 x 2868 at 3x |
| `ipad-13` | App Store, iPad 13" | 2064 x 2752 | 2064 x 2752 at 2x |
| `tablet` | Google Play tablet | 1800 x 3200 | 1800 x 3200 at 2x |
| feature graphic | Google Play | 1024 x 500 | |

- Store images: `docs/store/graphics/out/<locale>/<device>/NN-<screen>.png` and `out/<locale>/feature-graphic.png`. Not committed.
- Raw screenshots: `docs/store/screens/<locale>/<screen>.png` for the phone, `docs/store/screens/<locale>/<device>/<screen>.png` for the others. Committed: the website is made from them (README, "Website").

The order of the images is `scenes` in `tool/store_graphics/scenes.dart`: Game 4x4, Journey, Daily, the Daily album, Crop, Results, Toy Box, Home.

## How it works

Each image is a widget test (`tool/store_graphics/store_graphics_test.dart`):

1. It opens the real app with the test fakes, as a player who has played for a few weeks (`seedProgress` in `scenes.dart`): Stage 1 and most of Stage 2 starred, a 15-day Streak, three shells won, the Full Version owned so no ad shows. The clock is fixed at 19 December 2026, 20:02.
2. It goes to the screen and captures it at the device's size. There is no status bar.
3. It draws `StoreSlide` (`store_slide.dart`) around the capture: the headline and subhead, a plain device frame, and two props.

The fonts are the app's (Baloo 2), loaded in the test. Text in a widget test cannot fall back to system fonts, so a language whose script Baloo 2 does not cover (Chinese, Japanese, Korean, Thai, Arabic, Hindi and others) needs a Noto font loaded in `setUpAll` first.

## Common changes

- **Text:** `docs/store/graphics/strings/<locale>.json`. Each screen is `[headline, subhead]`; put the words to stress in the headline between `*`. `feature-graphic` is `[name, tagline]`; only the tagline is drawn, next to the logo.
- **A new language:** add `strings/<locale>.json` with the store's locale tag as the name (`de-DE`, `ja`). The app must support the language already. Right-to-left languages mirror the props.
- **Props:** `props/<name>.png`, transparent, no text. Placed in `slideProps` in `store_slide.dart`, relative to the device frame.
- **The app's UI changed:** run the command again and commit `docs/store/screens/`.
- **What a screen shows:** `seedProgress`, `gameInProgress` and the `switch` in `shoot`.

## Props

All props were made in Asset House with Nano Banana 3, transparent, 1:1 at 1K, then trimmed and resized to 640 px. `star`, `daily`, `streak`, `photos`, `hint` and `road` are the originals of the app's icons (`assets/images/` only has them at 120 px); `chest` is an unused candidate of the Toy Box icon. The others were made for the store images. Prompts and dates: [credits](../../credits.md).

Store rules to keep: no "Free", "#1", "Best", prices or store badges in the text, and no branded device frames.
