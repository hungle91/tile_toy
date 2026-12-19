# Childhood Sliding Puzzle Game Spec (Xocami)

Dec 12, 2026 · @Lê Viết Hùng

## Overview

Tile Toy: Sliding Puzzle (package id com.xocami.tiletoy) is a sliding tile game for Android and iOS, modeled on the 16-piece plastic toy from childhood and published under the Xocami studio. Version 1.0 rests on four pillars: the plastic toy shell, turning your own photos into puzzles, a daily puzzle, and levels that grow with the number of tiles.

Domain terms such as slide, move, shuffle, puzzle, level and game are used as defined in `GLOSSARY.md`.

**Product goals**

- Passive income from ads and a one-time purchase.
- Players feel like they are holding the real toy: it looks, sounds and vibrates the same.
- A game lasts 1 to 5 minutes, good for waiting time or a short break.

**Design principles**

- Fully playable offline, no sign-in required.
- The first game starts within 10 seconds of opening the app.
- No third-party characters, brands or copyrighted artwork.
- Bilingual Vietnamese and English from the first release.
- Ads never interrupt a game in progress.

Decided: the store name is "Tile Toy: Sliding Puzzle", the Vietnamese store listing is named "Tile Toy: Xếp Hình Tuổi Thơ", and the package id is com.xocami.tiletoy.

## Audience, platforms and technology

The app is built with Flutter for phones and tablets, for players aged 13 and up in Vietnam and internationally.

| Area | Decision |
| --- | --- |
| Players | 13+ only; core group is people aged 25–45 who remember this toy. The store listing does not target children, and the AdMob maximum ad content rating is G |
| Platforms | Android 8.0+ (API 26), iOS 15+; phones portrait only; tablets support both portrait and landscape from 1.0 |
| Framework | Flutter (latest stable), Dart; no game engine |
| Code structure | Game core is a pure Dart package puzzle\_core; the Flutter app is organized by feature |
| State management | No package: ChangeNotifier/ValueNotifier with constructor injection from a composition root. Xocami's existing apps share no single standard |
| Languages | Vietnamese, English (flutter\_localizations, ARB files) |
| Look and feel | Defined in `docs/design/design-system.md` and `docs/design/tokens.json`, which win over this spec on visual matters; cozy casual style, font Baloo 2 (bundled) |
| Local storage | JSON file on device (path\_provider), with version, checksum and a `.bak` copy of the last good save |
| Ads | AdMob only, via google\_mobile\_ads (built-in UMP for consent); no mediation |
| In-app purchase | in\_app\_purchase |
| Analytics, crashes | firebase\_analytics, firebase\_crashlytics |
| Sound, haptics | flutter\_soloud for low-latency click sounds; Flutter's built-in HapticFeedback |
| Photo pick, camera | image\_picker (Photo Picker on Android, PHPicker on iOS) |
| Backend | None in 1.0 and 1.1; 1.2 uses Firebase (Blaze plan with budget alerts): Cloud Functions, Firestore, Cloud Storage, Hosting |
| Package id | com.xocami.tiletoy (shared by Android and iOS); dev build: com.xocami.tiletoy.dev; Dart package name: tile\_toy |
| Flavors | dev and prod (dimension `env`, dev suffix `.dev`); one Firebase project with two apps; dev builds always use AdMob test ad units |
| Build | Android on the Windows machine; iOS built and signed on the Mac mini; GitHub Actions runs tests only |

**Constraints**

- Time budget about 12 hours/week, no hard deadline; coding mostly with Claude Code.
- Each issue should fit one 2–3 hour work session.
- No public social features, no content that needs moderation.

## Core gameplay

The player slides tiles into the empty space until the picture is whole again. Every puzzle is shuffled with legal moves, so every puzzle is solvable.

**Board**

- N×N board with N from 3 to 5 in 1.0; 6 is added in 1.2. The picture is whole: N² pieces, none missing.
- A **Parking slot** sits outside the grid, directly above the top-right cell. While the player solves the Puzzle, the picture's top-right piece (the **Parked tile**) waits there. When the empty space is at the top-right cell, the player can slide it down into that cell and back up, like on the real toy. Neither is a move, and while it is down no other tile can move.
- One empty space, resting at the top-right cell when solved.
- Goal state: tile i is at position i for every cell except the top-right one, which is the empty space. The Parked tile completes the picture there.
- A Puzzle starts with the Parked tile already in the slot. The player does not have to push it up first.

**Controls**

- A **slide** is one player action: the touched tile, which must be next to the empty space, shifts one cell into it. A tile further along the same row or column cannot move until the tiles between it and the empty space have moved (see `docs/adr/0003-a-slide-moves-one-tile.md`).
- Tap a tile next to the empty space to slide it.
- Drag with a finger: the tile follows the finger; released past halfway it snaps into place, otherwise it springs back.
- A swipe is a fast drag that starts on a tile: it completes the slide by velocity. There is no board-wide swipe.
- Tap a tile not next to the empty space: the tile bumps slightly with a "stuck" vibration, and no move is counted. A tap or drag on the Parked tile does the same, unless the top-right cell is empty.
- The board state updates as soon as an input is accepted and the animation follows, so a new input is never blocked while tiles are still sliding.

**Shuffling**

1. Start from the goal state.
2. Make k random legal moves (k = `shuffleMoves`; each move shifts one tile one cell) with a deterministic seeded PRNG, never immediately undoing the previous move.
3. If the result equals the goal state, or its Manhattan distance from the goal state is below `min(shuffleMoves ÷ 4, N²)`, reshuffle with seed + 1.
4. The same seed and the same k must produce the same puzzle on every device and every app version. The algorithm is frozen and carries a `shuffleVersion`; see `docs/adr/0001-32-bit-prng-and-frozen-shuffle.md` and `docs/adr/0002-parking-slot-and-shuffle-version-2.md`. The current version is 2.

The level tool picks seeds that pass step 3 first time, so Journey never reseeds at runtime; only Daily Puzzle and My Photos do.

**Moves and timing**

- A **move** is one tile shifting one cell, so every slide is one move. Moves are the unit for the move counter, par and `shuffleMoves`, matching how optimal solutions are counted.
- The clock starts on the first touch and stops when the app goes to the background or the pause menu opens.

**In-game help**

- Undo: step back the last slide, unlimited. The move count still goes up, by one.
- Hint: the solver guides the next 5 slides, making each tile blink in turn as the player follows; the hint ends early if the player slides anything else. The number of slides per hint lives in a config file. Hints do not affect stars. Usage limits follow the Monetization section.
- Tap the preview picture to see the original image enlarged, as large as the screen allows, over a dimmed background. It closes with its Close button, a tap on the background or Back. The clock keeps running while it is open.
- Until the player has opened the enlarged preview once, a tip under the preview points at it at the start of each Game except the First Game, and closes on the first Slide. The 5x5 tip goes first when both would show.
- Option to show small numbers in each tile's corner, for beginners.

**End of a game**

- When every grid tile is in place, the Parked tile slides from the slot into the top-right cell on its own. This is not a Move: it does not change the move count, Par, Undo or the Hint. Then a "snap" sound, the gaps between tiles close, the full picture appears, then the Results screen. With reduced motion the Parked tile is in place at once.
- An unfinished game is saved automatically after every slide and restored correctly after the app is killed.
- Each mode keeps one unfinished game. Continue on Home opens the most recent one, and starting a new game in a mode that already has one asks for confirmation first.
- Pause menu: Resume, Restart, Home.

## The childhood plastic toy shell

The plastic shell is the app's main differentiator, so every board sits inside the toy frame rather than a flat grid. Store screenshots must show off this shell.

**Visuals**

- Glossy plastic body, thick rim, rounded corners, a plastic key-ring loop and an embossed "TILE TOY" label (two lines), both placed clear of the Parking slot.
- The Parking slot is a recess in the well, one tile wide and one tile tall, above the last column. It joins the well like on the real toy and holds the Parked tile. Its size follows the board size.
- The preview picture is a small red-bordered square in the top-left corner, just like the real toy.
- Tiles are plastic with the image covering the whole face, a light top edge, a dark bottom edge and a 3 px gap. Each tile is offset randomly by about 1 px to look like the real thing.
- Exact colors, derived shades and drawing rules are in `docs/design/design-system.md`.
- Light scratches on the shell are optional, on by default.
- The shell is drawn with CustomPainter (or a PNG with centerSlice) so it scales correctly on every screen ratio and tablet. A fragment shader for the plastic sheen is deferred to 1.1.

**Shell styles**

| Shell style | Look | How to get it |
| --- | --- | --- |
| Yellow | Plain yellow | Default |
| Polka dots | Dots on pink | Earn 30 stars in Journey |
| Stripes | Diagonal stripes on blue | Keep a 7-day Daily Puzzle streak |
| Checks | Checks on green | Finish the 3x3 stage |
| Waves | Waves on orange | Solve 5 different photos of your own at least once each; deleting a photo later keeps the shell |
| Transparent | Clear plastic | Finish the 4x4 stage, or buy the Full Version |

Patterns are painted in code, not from texture images. A pattern covers the shell face around the board; the rim stays a solid darker line and the label plate stays plain.

The Full Version unlocks only the Transparent shell; every other shell is earned by playing. Players change the shell in Settings or right before playing one of their own photos.

**Sound**

- Click sound when sliding: 4–5 variants played at random with a slight pitch shift so it never gets repetitive.
- A "clack" when a tile hits the edge, a stuck sound on an invalid tap, a "snap" on winning.
- Ideally record the sounds from the real toy to get the right character.
- Background music is deferred to 1.1.

**Haptics**

- A very light vibration each time a tile stops.
- A medium vibration on hitting the edge or an invalid tap.
- A short vibration pattern on winning.
- Toggled separately from sound. Uses Flutter's built-in HapticFeedback (selectionClick, lightImpact, mediumImpact); add the vibration package if the win pattern needs it.

**Preview picture in the corner**

- Always shows the goal image in miniature.
- Press and hold to enlarge it in the middle of the screen; release to shrink it back.
- 1.1: the preview can be hidden. This is the hard "No Preview" variant and is tied to an achievement.

**Image rights**

- Image sources: generated with Nano Banana (Google AI Studio API), plus free images whose license allows commercial use and modification (for example CC0). Read each image site's terms carefully, since some forbid using images as the main content of a product. Each album keeps one consistent style; AI art and photos are never mixed in the same album.
- Journey and Daily images are square, 1024x1024 px.
- No third-party cartoon characters, mascots or logos.
- Record the source and license of every image in the project's credits file.
- The interface also needs one illustrated scene, seven room backgrounds and 12 illustrated icons, listed in the design system. They follow the same rules and go in the same credits file.

## Game modes

Version 1.0 has three modes that share one game screen: Journey, My Photos and Daily Puzzle. Challenge is added in 1.1.

### Journey (levels)

Levels are grouped into stages by board size. Within each stage, difficulty rises with the number of shuffle moves, so the difficulty curve is smooth instead of jumping when the size changes.

| Stage | Size | Levels | Shuffle moves | Unlock | Version |
| --- | --- | --- | --- | --- | --- |
| 1 | 3x3 | 20 | 15 → 60 | Available | 1.0 |
| 2 | 4x4 | 30 | 40 → 200 | Finish stage 1 | 1.0 |
| 3 | 5x5 | 30 | 100 → 400 | Finish stage 2 and earn 90 stars | 1.0 |
| 4 | 6x6 | 20 | 200 → 800 | Finish stage 3 and earn 180 stars | 1.2 |

- About 40 original images for the 80 levels of 1.0; each image is reused at two different sizes.
- Images are grouped into 5 themed albums of 8 images each: Animals, Food, Landscapes, Festivals, Cities.
- Stars are based on moves versus the level's par: 1 star for solving, and 2 or 3 stars for staying under a multiple of par. The multipliers are set per board size in a config file and tuned after playtesting, because par is optimal on 3x3 but not on larger boards. Starting values for 3x3: 3 stars at ≤ 2.0 × par, 2 stars at ≤ 3.0 × par.
- Par is precomputed by a Dart command-line tool in tool/ and stored in the level JSON file. 3x3 uses the optimal solution (A\*); 4x4 uses IDA\* run offline without the 300 ms hint limit; 5x5 uses min(row-by-row/column solver result, `shuffleMoves`), because undoing the shuffle is always a valid solution.
- Each level stores: id, imageId, size, seed, shuffleMoves, par.
- Levels unlock in order within a stage: solving level n with at least 1 star opens level n + 1. A stage is finished when every level in it has at least 1 star. Star conditions (stage unlocks, the Polka dots shell) count Journey stars only.
- Players can replay old levels for more stars; best moves and best time are kept.

### My Photos

Players turn their own photos into puzzles. Photos are processed and stored on the device and never uploaded before 1.2.

1. Pick a photo from the gallery or take a new one. Uses Android 13+ Photo Picker and iOS PHPicker, so no full-library permission is needed.
2. Crop to a square with drag and pinch.
3. Choose the size (3x3 to 5x5 in 1.0) and the shell.
4. Play. The photo is saved to My Collection with its own records per size.

- Photos are scaled down to 1024 px on the long side and stored in the app's private folder; removing one from the collection deletes the file. Photos are excluded from OS backups.
- Each game uses a new random seed, and `shuffleMoves` is fixed per size in a config file. Records are kept per photo and size.
- Free version: 1 new photo per day by the device's calendar date, watch a rewarded ad to add more. Full Version: unlimited.
- 1.2: a "Send challenge" button creates a private link. The recipient opens it, solves that exact photo with the same seed, and compares records with the sender. Photos stay on the server for at most 30 days; there is no public gallery.

### Daily Puzzle

Everyone plays the same puzzle each day. The puzzle is generated from a date seed, so no server is needed.

- Seed = FNV-1a 32-bit hash of "daily:" + date as yyyy-MM-dd. The date follows the player's local time: a new puzzle opens at midnight on the device. Everyone on the same calendar date gets the same puzzle.
- Size by weekday: Monday to Thursday 4x4, Friday 4x4 with more shuffling, Saturday and Sunday 5x5. Size and `shuffleMoves` per weekday are constants in puzzle\_core, frozen with `shuffleVersion`; the values are tuned by playtesting and fixed when 1.0 ships.
- Images come from a daily image pool: 1.0 ships with 30 images on a 30-day rotation, collected in a "Daily" album in the Toy Box; 1.2 downloads new images from a CDN. The day's image is not part of the determinism contract.
- Only the first solve counts; replays are allowed but not scored.
- A game counts for its puzzle's date if it is solved while the app has stayed open, even past midnight. If the app is reopened after the date has changed, the unfinished game of the old date is discarded.
- Countdown to the next puzzle.
- Streak: number of consecutive days the daily puzzle was solved or covered by a streak freeze.
- Streak freeze: the player holds at most 2. One is added every Monday (device time) and one per rewarded ad, each only while the player holds fewer than 2. When the app opens, each missed day uses one freeze automatically; if there are not enough, the streak resets to 0.
- Monthly calendar: each solved day shows that day's thumbnail; frozen days show their own icon; missed days stay empty.
- 1.0 does not defend against device clock changes (playing ahead, keeping a streak, extra daily allowances). The app must not crash or lose data when the date moves backward.
- 1.2: daily leaderboard. The server receives the move sequence and replays it to verify, since the puzzle is fully determined by the seed. Leaderboards are per calendar date; the server only accepts results for a date while that date is current in at least one time zone, to stop players from changing the device clock to play ahead.

### Challenge

Challenge ships after 1.0: Beat the Clock, Marathon and Memory in 1.1, Rotate and Two Blanks in 1.2. Its open design questions are settled before 1.1.

Challenge mode has five play styles that are harder than Journey: two timed styles (Beat the Clock, Marathon) and three rule-changing styles (Memory, Rotate, Two Blanks). Each style unlocks with progress and has its own levels or records.

| Style | Main rule | Sizes | Unlock | Version |
| --- | --- | --- | --- | --- |
| Beat the Clock | Solve one puzzle before time runs out | 3x3 to 5x5 | Finish 10 Journey levels | 1.1 |
| Marathon | Solve puzzles back to back, each solve adds time | 3x3, 4x4 | Finish 10 Journey levels | 1.1 |
| Memory | See the picture for a few seconds, then the tiles flip face down | 3x3, 4x4 | Finish 20 Journey levels | 1.1 |
| Rotate | Tiles are both misplaced and rotated; slide and rotate them back | 3x3, 4x4 | Finish the 4x4 stage | 1.2 |
| Two Blanks | Large board with two empty spaces, relaxed play. Needs a redesign before 1.1 design work starts: two empty spaces do not map onto one Parking slot. | 5x5, 6x6 | Finish the 4x4 stage | 1.2 |

**Shared rules for Beat the Clock and Marathon**

- Unlocks after the first 10 Journey levels, so new players don't face time pressure too early.
- Before each puzzle there is a 3-second 3-2-1 countdown with the preview shown large. The clock starts right after the countdown, without waiting for the first touch.
- Last 10 seconds: the clock turns red, the ticking speeds up, and there is a light vibration every second (if haptics are on).
- Pausing is allowed, but the board is covered while paused to prevent peeking. Going to the background pauses automatically.
- Undo still works. Each hint costs 10 seconds.
- Time's up: tiles freeze, "Time's up!" appears with the number of grid tiles in place (the Parked tile is not counted), plus a Retry button.

**Beat the Clock**

- 30 levels: 10 at 3x3, 10 at 4x4, 10 at 5x5, getting harder by shuffle moves.
- Time limit = max(the size's floor, par × seconds per move). The floor and seconds per move live in a config file and are tuned after playtesting.
- Stars by time left: 1 star for finishing in time, 2 stars with ≥ 25% of the time left, 3 stars with ≥ 50% left.
- When time runs out, the player can watch a rewarded ad for +30 seconds, at most once per game.

**Marathon**

- Starts with 120 seconds. Each solved puzzle adds time for the next one: +20 seconds after a 3x3, +60 seconds after a 4x4.
- Puzzles escalate: puzzles 1–3 are 3x3, 4–8 are lightly shuffled 4x4, from 9 on heavily shuffled 4x4.
- Score = number of puzzles solved; ties go to the lower total move count.
- Each run uses a random seed and personal records are kept. Marathon has no ad-based time bonus, to keep records fair.
- 1.2: "Weekly Marathon" uses one seed for everyone that week, with a leaderboard.

**Memory**

- At the start, the shuffled board is shown face up for 5 seconds (3x3) or 8 seconds (4x4), then every tile flips face down, showing only white plastic. The Parked tile is face up with the rest and flips down with them. The corner preview is hidden.
- Each game has 3 "peeks": tap the button and the whole board, Parking slot included, flips face up for 1 second, then back down.
- Normal: a grid tile flips face up and stays up once it reaches its correct spot. Hard: no feedback; tiles flip up only when the puzzle is solved. In both, the Parked tile flips face up when it slides home on the win.
- 20 levels (10 at 3x3, 10 at 4x4). Stars by peeks left: 3 peeks left = 3 stars, 1–2 left = 2 stars, none left = 1 star.
- Board logic is unchanged; only how tiles are displayed differs.

**Rotate**

- Each tile has an orientation of 0°, 90°, 180° or 270°. Goal: every tile in place and at 0°.
- Press and hold a tile for 0.3 seconds to rotate it 90° clockwise. No double-tap, because waiting to tell it apart from a single tap would add lag to sliding.
- Tiles can be rotated anywhere on the board. Each rotation counts as 1 move. The Parked tile is always at 0° and cannot be rotated.
- Shuffle: normal sliding random walk, then rotate some tiles at random from the seed.
- Par = sliding par + the minimum total rotations. Hints point to wrongly rotated tiles first, then to sliding moves.
- Only use images with a clear orientation; avoid symmetrical images where players can't tell which way is up.
- 20 levels (10 at 3x3, 10 at 4x4).

**Two Blanks**

> Needs a redesign before 1.1 design work starts: two empty spaces do not map onto one Parking slot. The rules below predate the slot.

- 5x5 or 6x6 board with two empty spaces; the goal has the last two spaces on the right of the bottom row empty.
- Tap a tile next to an empty space: it slides into that space. A tile next to both empty spaces slides toward the one in the swipe direction.
- Relaxed play: no timer, stars by moves versus par.
- Hints use the row-by-row/column solver, treating the second empty space as a tile to move to the last position.
- 20 levels (10 at 5x5, 10 at 6x6).

**Challenge rewards**

- Achievements: reach 10 puzzles in Marathon; 3 stars on all 30 Beat the Clock levels; solve a Hard 4x4 Memory puzzle without peeking.
- The Marathon record appears on Home and in the shareable result image.
- Completing each Challenge style unlocks a shell style or a dedicated image album.

## Engagement and retention features

The app keeps players through three loops: daily, they return for the daily puzzle and streak; weekly, for albums and shells about to unlock; long term, for their own photos and personal records.

| Feature | Description | Why it retains | Version |
| --- | --- | --- | --- |
| Guided first game | A 3x3 game shuffled 6 moves, with a hand pointing at the tile to tap; no intro screens, no sign-in | A win within the first 30 seconds | 1.0 |
| Toy Box | Every completed image goes into themed albums; unsolved images show as silhouettes, with an album completion rate | The urge to complete the collection | 1.0 |
| Streak and streak freeze | See Daily Puzzle | A daily return habit; missing one day isn't discouraging | 1.0 |
| Shell unlocks | See Shell styles | Visible rewards that fit the toy theme | 1.0 |
| Achievements | 12 achievements, for example: solve 3x3 under 10 seconds; solve 3x3 exactly at par; solve 4x4 without the preview; 30-day streak | Side goals for skilled players | 1.1 |
| Variants | Move Limit, No Preview, Classic Numbers (numbers 1–15 instead of a picture); unlocked with progress | A change of pace once the main mode feels familiar | 1.1 |
| Shareable result image | After a win, generate an image with the plastic shell, the solved picture, time, moves and the Tile Toy logo; share via the OS share sheet | Organic promotion without a backend | 1.0 |
| Personal records | Best time and best moves per size; a progress chart across solves is added in 1.1 | Seeing yourself get faster | 1.0 |
| Gentle reminders | Notify about a new daily puzzle and a streak at risk; opt-in, at most 1 notification per day | Brings players back without nagging | 1.1 |
| Anti-frustration tips | First time entering 5x5 shows the tip "solve the bottom row and left column first"; stuck for more than 3 minutes suggests the Hint button | Fewer drop-offs at the 4x4 to 5x5 jump | 1.0 |
| "One more game" rhythm | The Results screen has a prominent Next button; no ads during the first 3 games of each session | Longer sessions | 1.0 |
| Photo challenge links | See My Photos | Spreads among family and friends | 1.2 |
| Daily leaderboard | Ranked by time, then by moves | Light competition | 1.2 |
| Seasonal events | Limited-time albums for Tet, Mid-Autumn Festival, Christmas | A seasonal reason to return | 1.2 |

## Monetization

Free with ads, plus a one-time Full Version purchase. No virtual currency, nothing pay-to-win.

**Ads**

- Interstitials appear only when the player leaves the Results screen (any way out but Share, the back gesture included), from the 4th solved game of a session onward. After that, the next one needs both 3 more solved games and 4 minutes since the last ad; a rewarded ad watched also restarts those 4 minutes. Never during a game, never on the first day after install. A session lasts from the app coming to the foreground until it has stayed in the background for more than 30 minutes. Only solved games (Results shown) count, in every mode except the First Game. The first day is the 24 hours after the first launch. An ad that is not ready is skipped: the player never waits for one. The numbers live in the app config, to tune after playtesting.
- No banners, because banners break the feeling of holding a toy.
- Rewarded ads, always started by the player: +3 hints, +1 own photo for the day, +1 streak freeze (while the player holds fewer than 2).
- Consent uses Google UMP (GDPR) and ATT on iOS; without consent, serve non-personalized ads only.
- The first launch only runs UMP's region check, with no UI. Regions that require consent (EEA, UK, Switzerland) see the UMP form right away; everyone else goes straight to the first game. The ATT prompt on iOS waits until the first interstitial is due and shows in its place, so the player is not interrupted twice; it counts as that ad. Firebase Analytics follows the UMP result; there is no separate consent screen.

**Paid products**

| Product | Contents | Price | Type | Version |
| --- | --- | --- | --- | --- |
| Full Version | Removes interstitials, unlimited own photos, unlocks the Transparent shell, unlimited hints | USD 2.99 (decided); other countries use the store's equivalent price tier | Non-consumable | 1.0 |
| Special shell packs | Wood shell, metal shell, Mid-Autumn toy shell | USD 0.99 per pack (proposed) | Non-consumable | 1.2 |

- The free version has 3 hints per day; the allowance resets on the device's calendar date.
- The free version can still play every level and daily puzzle.
- Restore Purchases button (required on iOS).
- Entitlements are stored on the device and re-checked with the store each time the app opens.

## Screens and UI flow

A five-tile tab bar (Home, Journey, Daily, Photos, Toy Box) opens the three modes of 1.0, and all of them lead into the same game screen and Results screen. Challenge joins them in 1.1.

```mermaid
flowchart TD
    Home[Home] <--> Side[Toy Box, Shop, Settings]
    Home --> Journey[Journey<br/>levels 3x3 to 5x5]
    Home --> Daily[Daily Puzzle<br/>same puzzle for all]
    Home --> Challenge[Challenge, from 1.1<br/>special rule sets]
    Home --> Photos[My Photos<br/>from your gallery]
    Journey --> Game[Game screen<br/>slide, hint, preview]
    Daily --> Game
    Challenge --> Game
    Photos --> Game
    Game -- solved --> Results[Results<br/>stars, records, share]
    Results -- Next --> Game
    Results -- Back to Home --> Home
```

From Results, Next depends on the mode: Journey opens the next level, or the level map at the end of a stage; Daily Puzzle has no Next and offers a button back to the calendar; My Photos offers Play again with a new seed. Toy Box is a tab; Shop and Settings are icons at the top of Home; Achievements joins them in 1.1.

| Screen | Main content |
| --- | --- |
| Home | The toy resting on an illustrated wooden study desk, showing the unfinished game as it was left (a solved 4x4 toy when there is none); Shop and Settings icons on top; a Continue card for an unfinished game; a Daily card with the streak and countdown; a Journey progress card; the tab bar |
| Level map | Stages by size; each level shows a thumbnail and its stars; locked levels show a padlock |
| Daily Puzzle | Monthly calendar, current streak, streak freezes left, Play today's puzzle button |
| My Photos | Collection grid, Add photo button, square crop screen, size and shell selection |
| Challenge (1.1) | Five cards: Beat the Clock, Marathon, Memory, Rotate, Two Blanks; locked cards show their unlock condition; each style has its own level list or records |
| Game screen | The plastic shell fills most of the screen; top: moves, time, pause; bottom: Undo, Hint; the tab bar is hidden |
| Results | Completed picture, stars, moves, time, new records; Next (per mode), Retry, Share, Home buttons |
| Toy Box | Themed albums, completion rates, unlocked shells |
| Achievements (1.1) | List of achievements with progress for each |
| Shop | Full Version, Restore Purchases |
| Settings | Sound, haptics, tile numbers, shell scratches, language, ad consent; music and notifications are added in 1.1 |

Phones are locked to portrait. Tablets rotate freely from 1.0: in landscape, the board sits on the left at full screen height, and a right-hand column holds the preview, moves, time and buttons; list screens use grids with more columns, and the tab bar becomes a rail on the left. Rotating mid-game never loses state or stops the clock.

## Technical architecture

Game rules, shuffling and the solver live in a pure Dart package `puzzle_core` (in `packages/`), with no Flutter dependency, tested with `dart test` and portable to the backend in 1.2. The app is organized by feature in `lib/features/`, with shared code in `lib/core/`.

| Module | Responsibility | Depends on |
| --- | --- | --- |
| puzzle\_core/board | BoardState (an N×N board with one empty space resting at the top-right cell when solved, and no rotation in 1.0; the Parking slot is display only, not board state; two empty spaces and per-tile rotation arrive with Rotate and Two Blanks in 1.2), Slide (move one tile next to the empty space into it), IsSolved, move counting, undo | None |
| puzzle\_core/random | Deterministic PRNG (Mulberry32, 32-bit operations only) and seed hashing (FNV-1a 32-bit); not dart:math Random, whose sequence is not guaranteed to stay the same across SDK versions | None |
| puzzle\_core/shuffle | Seeded random-walk shuffle by move count, minimum distance check; frozen and versioned with `shuffleVersion`, pinned by golden-vector tests | board, random |
| puzzle\_core/solver | Optimal A\* for 3x3; IDA\* with Manhattan + linear conflict for 4x4, with timeout; row-by-row/column solver for 5x5 and up | board |
| core/progress | SaveService, stars, streaks, unlocks, records; achievements in 1.1 | path\_provider |
| core/feedback | AudioService, HapticService | flutter\_soloud, HapticFeedback |
| core/monetization | AdsService, Store, FullVersion, ad frequency rules | google\_mobile\_ads, in\_app\_purchase |
| core/analytics | Analytics and Crashlytics wrapper | firebase\_analytics, firebase\_crashlytics |
| features/board | BoardWidget, TileWidget; cutting the image into tiles with drawImageRect; tap/swipe/drag gestures; animation; calling the solver in an isolate (Isolate.run) | puzzle\_core |
| features/shell | Plastic shell with CustomPainter, shell styles, preview, win effect | features/board |
| features/journey, daily, my\_photos; challenge and variants in 1.1 | Game modes; LevelRepository reads level JSON files from assets | features/board, core/progress |
| features/photo\_import | Pick and take photos, square crop screen, compression, file storage | image\_picker, image |
| app | Router (go\_router), theme typed by hand from `docs/design/tokens.json`, tab bar, l10n, Home, Settings, Shop | everything |
| tool/ | Dart CLI to generate levels (seed, par), import images, export JSON | puzzle\_core |

**Technical requirements**

- Services use interfaces and are injected through a simple composition root, so they can be swapped for fakes in tests. There is no state management package: screens listen to ChangeNotifier/ValueNotifier objects.
- A 4x4 hint returns within 300 ms; on timeout, fall back to the row-by-row/column solver.
- Saves are atomic (write a temp file, then rename) and carry a version field for migrations. The checksum only detects corruption; a corrupt save falls back to the `.bak` copy of the last good save.
- OS backup (Android Auto Backup, iCloud) covers the save file only. User photos are excluded, which on iOS needs a few lines of Swift to mark the photo folder. After a restore, photos whose file is missing are dropped from the collection.
- The solver always runs in an isolate, never on the UI thread.
- 60 fps on a mid-range Android phone with 4 GB RAM.
- Material 3 widgets are themed from the design tokens; only the raised button, the card and the tab bar are custom widgets. Text scaling is capped at 1.3×.

**Data stored on device (SaveData)**

- version, settings (sound, haptics, tile numbers, language, current shell style)
- journey: per levelId, stars, best moves, best time
- daily: solved dates with results, frozen dates, current streak, longest streak, streak freezes
- myPhotos: per photo, file name and records by size
- unlocks, entitlements, hints left today; achievements in 1.1
- inProgress: one unfinished game per mode (image source, size, seed, board state, moves, time, slide history for undo)

**Backend (1.2, Firebase)**

- `submitDaily(date, moves[])`: the server rebuilds the puzzle from the seed, replays the moves, and records the result only if it really ends solved.
- `getDailyLeaderboard(date)`.
- `createChallenge(image, size, seed)` returns a private link that expires after 30 days (images auto-deleted by a Cloud Storage lifecycle rule); opened via Android App Links and iOS Universal Links, with the two domain verification files hosted on Firebase Hosting.
- Anonymous sign-in, no email collected.
- New daily images are downloaded from a CDN (direct file download, cached on device).

## Analytics, KPIs and release scope

Version 1.0 runs fully offline with 3x3 to 5x5; 1.1 adds the offline retention features, and everything that needs a server moves to 1.2. The metrics below decide whether to invest in 1.2.

**Analytics events**

| Event | Parameters |
| --- | --- |
| tutorial\_complete | duration\_s |
| level\_start | mode, size, level\_id, variant |
| level\_complete | mode, size, level\_id, moves, time\_s, stars, hints\_used, undos |
| level\_quit | mode, size, level\_id, moves, time\_s |
| hint\_used | mode, size, source (free, rewarded, premium) |
| daily\_complete | date, size, moves, time\_s, streak |
| streak\_lost | streak\_length |
| photo\_import | size, source (gallery, camera) |
| share\_result | mode, size |
| shell\_change | style |
| ad\_shown | type, placement |
| iap\_purchase | product\_id |
| challenge\_end (1.1) | kind (beat\_the\_clock, marathon, memory, rotate, two\_blanks), level\_id, moves, puzzles\_solved, time\_left\_s, peeks\_used, result (win, timeout), extra\_time\_ad |

**Target KPIs (proposed)**

| Metric | Target |
| --- | --- |
| Day 1 retention | ≥ 35% |
| Day 7 retention | ≥ 12% |
| Day 30 retention | ≥ 5% |
| Average session length | ≥ 6 minutes |
| First game completion | ≥ 90% |
| Users who try My Photos | ≥ 25% |
| Crash-free users | ≥ 99.5% |
| Store rating | ≥ 4.5 |

**Release scope**

| Version | Contents |
| --- | --- |
| 1.0 | Core gameplay, plastic shell in 6 styles, Journey with 80 levels (3x3 to 5x5), My Photos (on-device), Daily Puzzle with streak and calendar, Toy Box, guided first game and tips, shareable result image, personal bests, ads, Full Version, bilingual |
| 1.1 | Offline and not gated by KPIs: Challenge (Beat the Clock, Marathon, Memory), achievements, variants, notifications, progress chart, background music, plastic-sheen shader |
| 1.2 | Only if KPIs are met: backend, daily leaderboard and Weekly Marathon, Rotate and Two Blanks challenges, photo challenge links, 6x6 board and stage 4, daily images via CDN, special shell packs, seasonal events |
| After 1.2 | Idea: rectangular boards |

## Suggested epics and issues

The live backlog for 1.0 is on GitHub at <https://github.com/hungle91/tile_toy/issues>: issues 1 to 10 are parent issues and 11 to 48 are their sub-issues, cut as vertical slices with blocked-by edges and a suggested model and effort. This section is the original plan by epic, kept for reference. It is no longer the list of work, and several of its items are already built in whole or in part.

Version 1.0 has 12 epics and 40 issues, 1.1 adds 6 and 1.2 adds 7; each issue fits one 2–3 hour session. The GitHub issues were written from this table and from the sections above, split and merged where a vertical slice worked better.

Epics: E1 Setup, E2 Board core, E3 Solver and hints, E4 Rendering and controls, E5 Plastic shell, E6 Journey, E7 My Photos, E8 Daily Puzzle, E9 Retention, E10 Monetization, E11 Infrastructure, E12 Release, E13 Version 1.2.

| ID | Issue | Version | Depends on |
| --- | --- | --- | --- |
| E1-1 | Create the Flutter project: puzzle\_core package in packages/, lib/core and lib/features folders per the module table, package id com.xocami.tiletoy (Android and iOS), Dart package name tile\_toy, phones locked to portrait and tablets free to rotate, dev/prod flavors (dimension env, dev suffix .dev) | 1.0 | — |
| E1-2 | Set up dart test for puzzle\_core, widget tests for the app, automated test runs with GitHub Actions | 1.0 | E1-1 |
| E1-3 | Android (AAB) build on Windows and iOS build on the Mac mini, with signed builds | 1.0 | E1-1 |
| E2-1 | BoardState with one empty space, line-shifting Slide, IsSolved, move counting per tile; unit tests | 1.0 | E1-2 |
| E2-2 | Deterministic PRNG (Mulberry32) and seed hashing (FNV-1a 32-bit); test that the same seed gives the same sequence | 1.0 | E1-2 |
| E2-3 | Seeded random-walk shuffle by move count, minimum distance check, shuffleVersion and golden vectors; test that 10,000 seeds are all solvable | 1.0 | E2-1, E2-2 |
| E2-4 | Undo, clock, pause; serializing an unfinished game | 1.0 | E2-1 |
| E3-1 | Optimal A\* solver for 3x3 | 1.0 | E2-1 |
| E3-2 | IDA\* solver for 4x4 with timeout, running in an isolate | 1.0 | E3-1 |
| E3-3 | Row-by-row/column solver for 5x5 and up, also the fallback for 4x4 | 1.0 | E2-1 |
| E3-4 | Hint button: guides 5 slides with blinking tiles, hint count by entitlement | 1.0 | E3-2, E3-3, E4-3 |
| E4-1 | BoardWidget: cut the image into tiles with drawImageRect, layout that adapts to phones, tablet portrait and tablet landscape | 1.0 | E2-1 |
| E4-2 | Tap, swipe and finger-drag input with snapping; feedback for invalid taps | 1.0 | E4-1 |
| E4-3 | Slide animation and win effect | 1.0 | E4-2 |
| E4-4 | Complete game screen: top bar (moves, time), undo, hint, pause, Results screen | 1.0 | E4-3, E2-4 |
| E5-1 | Plastic shell with CustomPainter per the design system: 6 styles (plain, four patterns, transparent) with derived shades, key-ring loop, embossed label, scratches | 1.0 | E4-1 |
| E5-2 | Corner preview: press and hold to enlarge | 1.0 | E5-1 |
| E5-3 | Low-latency AudioService (flutter\_soloud) and sound set (random variants) | 1.0 | E4-3 |
| E5-4 | HapticService using HapticFeedback, on/off | 1.0 | E4-3 |
| E6-1 | Level JSON format and Dart command-line tool to generate seed and par | 1.0 | E2-3, E3-1, E3-2, E3-3 |
| E6-2 | Level map screen: stages, stars, unlocks | 1.0 | E6-1, E11-1 |
| E6-3 | Content: 40 Journey images, 30 Daily images, 80 levels, license credits | 1.0 | E6-1 |
| E6-4 | Interface art: 1 illustrated scene, 7 room backgrounds and 12 illustrated icons, with license credits | 1.0 | — |
| E7-1 | Pick and take photos with image\_picker | 1.0 | E1-1 |
| E7-2 | Square crop screen, size and shell selection; compress and save the photo | 1.0 | E7-1 |
| E7-3 | My Collection: per-photo records, deleting photos, free-version limit | 1.0 | E7-2, E10-2 |
| E8-1 | Generate the daily puzzle from a seed, size by weekday, countdown, only the first solve counts | 1.0 | E2-3 |
| E8-2 | Streak, streak freeze, monthly calendar | 1.0 | E8-1, E11-1 |
| E9-1 | Toy Box (albums) and the shell unlock system | 1.0 | E6-2, E5-1 |
| E9-2 | 12 achievements and the Achievements screen | 1.1 | E11-1 |
| E9-3 | Variants: Move Limit, No Preview, Classic Numbers | 1.1 | E4-4 |
| E9-4 | Shareable result image and share sheet | 1.0 | E4-4 |
| E9-5 | Guided first game and anti-frustration tips | 1.0 | E4-4 |
| E9-6 | Opt-in local notifications | 1.1 | E8-2 |
| E9-7 | Challenge – style picker and Beat the Clock: 30 levels, time limits from the config file, 3-2-1 countdown, stars by time left, +30 seconds via rewarded ad | 1.1 | E4-4, E6-1, E10-1 |
| E9-8 | Challenge – Marathon: escalating puzzle sequence, time added after each puzzle, score and personal records | 1.1 | E9-7 |
| E9-9 | Challenge – Memory: face-down tiles, 3 peeks, Normal/Hard, 20 levels | 1.1 | E9-7 |
| E10-1 | AdsService: interstitial, rewarded, frequency rules, UMP, ATT | 1.0 | E4-4 |
| E10-2 | Full Version IAP, restore purchases, Entitlement | 1.0 | E11-1 |
| E11-1 | SaveService: JSON, version, checksum, atomic writes, `.bak` fallback, OS backup rules, migrations | 1.0 | E2-4 |
| E11-2 | vi/en localization with ARB files for every string | 1.0 | E1-1 |
| E11-3 | Firebase Analytics, Crashlytics and the events in the analytics table | 1.0 | E1-1 |
| E11-4 | Home, tab bar navigation with go\_router, Settings screen | 1.0 | E11-2, E11-5 |
| E11-5 | Theme and base widgets from the design tokens: Baloo 2, color roles, raised button, card, tab bar | 1.0 | E1-1 |
| E12-1 | Bilingual store listing named "Tile Toy: Sliding Puzzle" (Vietnamese: "Tile Toy: Xếp Hình Tuổi Thơ"), screenshots showing off the shell, icon, privacy policy | 1.0 | E5-1 |
| E12-2 | Internal testing and Google Play closed testing | 1.0 | E1-3 |
| E13-1 | Firebase backend (Blaze plan, budget alerts), anonymous sign-in, submitDaily verified in Cloud Functions (puzzle\_core ported to TypeScript), daily leaderboard and Weekly Marathon | 1.2 | E8-1 |
| E13-2 | Photo challenge links, App Links/Universal Links | 1.2 | E13-1, E7-3 |
| E13-3 | 6x6 board and stage 4 (20 levels) | 1.2 | E6-1 |
| E13-4 | Download daily images from a CDN | 1.2 | E8-1 |
| E13-5 | Special shell packs and seasonal events | 1.2 | E10-2 |
| E13-6 | Challenge – Rotate: per-tile orientation in BoardState, press-and-hold to rotate, shuffling with rotation, par and hints, 20 levels | 1.2 | E9-7, E3-4 |
| E13-7 | Challenge – Two Blanks (needs a redesign before 1.1 design work starts, see the Challenge section): BoardState with 2 empty spaces, slide-toward-nearer-blank rule, row/column hints, 20 levels at 5x5–6x6 | 1.2 | E9-7, E3-3, E13-3 |

Suggested order: E1 → E2 → E4 → E5 to get a playable game with the real plastic shell early, then E3, E11, E6, E8, E7, E9, E10, E12.

## Acceptance criteria, risks and open questions

Version 1.0 ships only when every criterion below is met.

**Acceptance criteria for 1.0**

- [ ] 10,000 random seeds at each size all produce solvable puzzles that are not the goal state.
- [ ] The same seed gives the same puzzle in dart test, on Android and on iOS, and matches the golden vectors.
- [ ] 3x3 hints are always optimal; 4x4 hints return within 300 ms on a mid-range device.
- [ ] 60 fps while sliding on a mid-range Android phone with 4 GB RAM.
- [ ] An unfinished game restores correctly after killing the app mid-game.
- [ ] Every mode is playable offline; only ads need a connection.
- [ ] User photos never leave the device (verified with a network log) and are excluded from OS backups.
- [ ] No third-party imagery; every image has its source and license in the credits file.
- [ ] 100% of displayed strings exist in both Vietnamese and English.
- [ ] Text contrast is at least 4.5:1 and every control is at least 48 px, as the design system requires.
- [ ] Ads never appear during a game and follow the frequency rules in Monetization.
- [ ] Buy the Full Version, uninstall, reinstall, restore purchases: all entitlements come back.

**Risks**

| Risk | Mitigation |
| --- | --- |
| Saturated sliding puzzle market | Store screenshots and a short video showing off the plastic shell; keywords "retro", "childhood", and in Vietnamese "tuổi thơ", "đồ chơi xưa" |
| Copyright disputes over AI images | Only use tools that allow commercial use; keep the prompt and source of every image |
| Players drop off at the 4x4 to 5x5 jump | Anti-frustration tips, hints, gradual increase of shuffle moves in stage 3 |
| Low retention after the first week | Daily puzzle, streaks, albums; track D7 to decide on 1.2 |
| 4x4 solver too slow on weak devices | Timeout and row-by-row/column fallback |
| Google judges the toy look as appealing to children | Declare 13+ only; store art aims at adult nostalgia; AdMob ad content rating capped at G |
| New personal Google Play accounts must run closed testing before production | Recruit testers early; check the current tester count and day requirements before planning |

**Open questions**

- [x] Vietnamese name: decided, "Tile Toy: Xếp Hình Tuổi Thơ".
- [x] Full Version price: decided, USD 2.99.
- [x] Mediation: decided, AdMob only, no mediation.
- [x] Backend for 1.2: decided, Firebase.
- [x] Daily puzzle reset time: decided, midnight in the player's local time.
- [x] Image sources: decided, generated with ChatGPT plus free images with a suitable license.
- [x] Landscape on tablets: decided, supported from 1.0.
- [ ] Daily Puzzle `shuffleMoves` per weekday: tune by playtesting, then freeze when 1.0 ships.
- [x] Definition of "stuck" for the hint suggestion: see Stuck in GLOSSARY.md.
- [ ] Challenge and Variants design questions: settle before 1.1.
