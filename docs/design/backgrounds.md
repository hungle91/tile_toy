# Room backgrounds and the desk scene

Written 2026-12-18. Agreed with the studio owner on 2026-12-18. This file is the brief for the art and the rules for the code that shows it. The art landed on 2026-12-18: [design-system.md](design-system.md) now carries the rules (section 5 lists where) and [../credits.md](../credits.md) the prompts. This file keeps the reasons and the method.

## 1. Decisions

| # | Decision | Reason |
|---|---|---|
| B1 | Every screen shows a room background, the Game, Results and Crop screens included. This replaces D14. | The owner wants the whole app to feel like one place. |
| B2 | 7 room backgrounds. The one for a date is `days since 1970-01-01 % 7`, counted on the calendar date alone, like `dailyImageId`. | After the blur they differ mostly in light and color, so more than 7 would look alike while each one costs a generation, a consistency check and a credits entry. A fixed weekday rhythm. |
| B3 | All 7 show the same study room from the same camera, at different moments of the day and weather. No seasons, no night. | One place where time passes. Snow would show in July on a weekly cycle; a night scene turns muddy under the veil. |
| B4 | The blur is baked into the files. A cream veil, the `page` color at a set opacity, is laid over the picture at run time. | No blur cost at run time. The veil is a token, tuned by eye without exporting again. |
| B5 | The room background stays still while the content scrolls. | It reads as the room, not as part of the content. |
| B6 | Each page paints its room background itself. | The default page transitions stay: a page that slides in brings its room background, and since the pictures are blurred and alike, its edge barely shows. One picture behind transparent pages would show both pages' content during a slide. |
| B7 | The room background of the day is picked when the app starts and when it comes back to the foreground, and held until then. | A page opened after midnight would otherwise differ from the pages under it, and the room would change in the middle of a Game. |
| B8 | One veil opacity for every screen. If the board looks busy in the running app, the screens where a Game is played get a stronger one. | One rule until the running app shows a need for two. |
| B9 | Home keeps the desk scene, one fixed picture that does not follow the day. It is made again (section 4). Below it, the cards sit on the room background, and the scene fades to transparent instead of to `page`. | The desk is Home's identity and is in the spec. Seven desks would cost seven more pictures for a difference that the fade hides. |
| B10 | The share image keeps the plain `page` color. | Whoever receives it does not know about the room backgrounds, and the solved picture stands out more. |
| B11 | Text that sits straight on a room background is in `text`, never `textMuted`. Text on cards, chips and buttons keeps its colors. Chosen on 2026-12-18 over a stronger veil. | The wood of the desk and the shelf stays dark after the blur. For `textMuted` to reach 4.5:1 the veil had to reach 88%, which hid the room. With `text`, 60% is enough. |
| B12 | Each room background is blended 35% toward the color of its moment when it is exported (section 3.2). Chosen by the owner on 2026-12-18, after seeing the seven with and without the tint. | Under the blur and the veil only the window told the seven apart, and it is too small: the days looked the same. A lower veil did not help and failed the contrast. Tinted, each day has its own color, and the darkest pixel gets lighter. |
| B13 | The room backgrounds are exported at the full width of the original (864 px) with a light blur of 2 px (section 3.2). Chosen by the owner on 2026-12-18, after seeing four levels on a phone-sized mock, over the first export (540 px, blur 12). | At 540 px and blur 12 the room could not be told apart from a smear of color: a phone stretched it about 3.5 times over the blur. At 864 px with blur 2 the window, the shelf and the chair read as a room, still soft behind the content. The darkest pixel still reaches 5.03:1 with `text`; without any blur it fell to 4.68:1 and the files grew to about 67 KB. |

## 2. Rules for the code

- Index of the day: `days % 7` as in B2, file `background_<index + 1>` (01 to 07). 1970-01-01 was a Thursday, so `background_01` shows on Thursdays.
- The index lives in one notifier, `RoomOfTheDay`, built in `main.dart` and passed to `buildRouter`. It is set at launch and each time the app is shown after being hidden (`onShow`), not when a system sheet such as the notification shade closes over a running Game.
- Each page paints, from the back: `page` until the picture is decoded, the picture with `BoxFit.cover` centered, then the veil, then its content. The picture does not scroll. The router wraps every page in `RoomBackground` (`lib/core/widgets/room_background.dart`); the Game, Results and Crop screens have a transparent `Scaffold`.
- Veil: a new role token `pageVeil`, `page` at 60% to start, in `tokens.json` and `tokens.dart`.
- Contrast: text sits straight on the room background in titles, section headings, the shell picker of the Toy Box (swatch names and unlock conditions) and the hint of the Crop screen. The messages of the Photos and Shop screens sit on cards. Following B11, the `caption` and `label` styles there take the `text` color. The shell picker takes it only in the Toy Box (its `textColor`); on the cards of Settings and the Photo screen it keeps `textMuted`. `test/room_background_test.dart` decodes every room background, lays the veil over it as Flutter blends it, and checks that `text` (`#4A3626`) reaches 4.5:1 on every pixel. That needs a relative luminance of at least 0.366 after the veil; under a 60% veil, no blurred area may be darker than a grey of about `#363636`. If a picture fails, raise the veil or make the picture again; never lower the target.
- Home: the desk scene uses `Alignment.center` (section 4) and fades to transparent at the bottom 30% of its height.
- The share card keeps `AppColors.page`.

## 3. Room backgrounds

### 3.1 Generation

Nano Banana 3 through Asset House, as for the puzzle pictures ([credits](../credits.md)). Aspect 3:4 at 1K. A 3:4 picture loses about 40% of its width on a phone and about 45% of its height on a tablet held sideways, which the blur makes harmless. Nothing important sits near the edges.

The desk scene (section 4) is made first. `background_03` (noon, the most neutral light) is made next, with the desk scene as its reference image, so the room shares the desk's wood and style. The other six use `background_03` as the reference image.

Each prompt is `<room>. <moment>. <style> <reference sentence>`.

Room: "The inside of a cozy study room seen from just behind a wooden desk, looking toward a large window with sheer white curtains tied back at both sides and a cushioned window seat, in the middle of the far wall, a pale wooden bookshelf with books and small plants on the left wall, a hanging plant and a round paper lamp near the window, a soft armchair with a knitted blanket on the right, a light rug on the floor"

Style: "Soft 3D clay toy illustration, rounded chunky shapes, smooth matte clay texture, warm honey and cream palette with soft pastel accents, gentle soft lighting. Bright, airy, high-key image: light cream walls, pale honey wood, a light floor, no dark areas, no deep shadows, no black. Full-frame interior with no people and no animals. No text, no writing, no logos, no characters from existing media."

Reference sentence for `background_03`: "Same art style, wood, materials and palette as the reference image, which shows the top of the desk this room is seen from."

Reference sentence for the other six: "Same room, same camera angle, same furniture and same layout as the reference image; only the light, the weather and the view outside the window change."

| File | Moment |
|---|---|
| `background_01` | Early morning: soft pale mist outside the window, cool cream and pale blue light |
| `background_02` | Morning: bright sun streaming through the window and the sheer curtains, warm stripes of light on the floor and the armchair |
| `background_03` | Noon: a clear blue sky with white puffy clouds and green treetops outside, bright even daylight |
| `background_04` | Rainy afternoon: light rain drops on the window glass, soft grey-blue overcast light, the room still bright and cozy |
| `background_05` | Just after the rain: a soft rainbow in the sky outside, wet green leaves sparkling, fresh bright light |
| `background_06` | Late afternoon: golden sunlight falling across the bookshelf, long soft warm light |
| `background_07` | Sunset: a peach and pink sky outside the window, a warm glow in the room, the round paper lamp switched on |

In these pictures the light comes from the window, not from the top-left as design-system section 10 asks of every illustration. The veil keeps the difference quiet; section 10 notes the exception.

### 3.2 Export

1. Keep the original at its full size, 864 by 1152 px (B13).
2. Gaussian blur, radius 2 px. The window, the shelf and the chair stay recognizable as a room; fine edges soften.
3. Blend 35% toward the tint of the moment (B12): `background_01` `#C4D3E6`, `02` `#FFE2A0`, `03` `#BFE0F5`, `04` `#AEBBCB`, `05` `#C2E8CF`, `06` `#F8C27A`, `07` `#F6ACA6`.
4. WebP, quality 90, to `assets/images/backgrounds/background_01.webp` to `background_07.webp`. No 2x or 3x variants: under the veil and the blur, the scale-up does not show. Each file is about 28 to 30 KB.

The sharp originals stay in Asset House.

### 3.3 Accept a picture when

- It shows the same room and the same framing as `background_03`.
- It passes the contrast test of section 2.
- It has no text, no people and no animals.

## 4. Desk scene

### 4.1 Why it is made again

The current `home_scene.png` is 9:16, made for a full screen. Home shows it in a strip 320 px high (`_sceneHeight`) with `BoxFit.cover` and `topCenter`, so:

- A phone shows only the top 42 to 50% of it; the notebook never appears. A tablet held sideways shows the top 13 to 18%: pencil tips and leaf tops above the toy on bare wood.
- The pencil cup and the plant are about 100 to 120 px wide on a phone, close to the toy's 150 px, and larger than the toy on a tablet. The toy does not read as the hero (D3).
- The Shop button sits on the pencil cup and the Settings button on the plant.

### 4.2 Layout

The strip is the full screen width and 320 px high. The picture is 21:9 and shown with `BoxFit.cover` and `Alignment.center`. In fractions of the picture, x from the left and y from the top:

| Screen width | What shows |
|---|---|
| 360 px, narrowest phone | x 0.26 to 0.74, all of y |
| 430 px, largest phone | x 0.21 to 0.79, all of y |
| 600 px, smallest tablet held upright | x 0.10 to 0.90, all of y |
| 1024 px | all of x, y 0.14 to 0.86 |
| 1366 px, largest tablet held sideways | all of x, y 0.23 to 0.77 |

Every screen shows x 0.26 to 0.74 and y 0.23 to 0.77.

What covers the picture:

- The toy: 150 px wide and 204 px high, centered, from y 0.33 to 0.96 of the strip. On the narrowest phone it covers x 0.40 to 0.60.
- The Shop and Settings buttons: 48 px, in the top corners, below the status bar. On every screen they end above y 0.40 of the picture.
- The fade: the bottom 30% of the strip, which starts at y 0.61 of the picture on the largest tablet.

So, in fractions of the picture:

- Left prop (pencil cup): centered near x 0.33, y 0.55.
- Right prop (plant): centered near x 0.67, y 0.55.
- Each prop fits in 0.08 of the width and 0.26 of the height, between y 0.42 and 0.68. That leaves about 20 px between each prop and the toy on the narrowest phone.
- x 0.40 to 0.60 is empty wood behind the toy.
- Outside x 0.26 to 0.74 there is only plain wood, which wider screens show.
- On the largest tablet the lower part of each prop sits in the start of the fade. That is accepted: there the desk fades into the room behind the cards.

A candidate whose props are slightly off may be shifted or cropped, as long as the wood still reaches every edge.

### 4.3 Generation

Nano Banana 3 through Asset House, 21:9 at 2K (3059x1311), in two rounds.

Round 1, with the current `home_scene.png` as the reference image, gave the right style but put the props too far out (about x 0.20 and 0.78) and too large, so a narrow phone would barely show them. Round 2 used the best round 1 picture as the style reference and a flat layout guide as a second reference: plain wood color with a brown cup shape at x 0.305 to 0.355 and a green plant shape on a cream pot at x 0.63 to 0.70, both between y 0.43 and 0.68. All four round 2 candidates landed inside the zones of section 4.2; the second one was picked on 2026-12-18.

Round 2 prompt: "A wide view of the top of a light honey wooden study desk, seen from the front and slightly above, soft daylight from the top-left, fine wood grain running from left to right. Only two small props: a small terracotta pencil cup with three colored pencils and a small cream pot with a round green leafy plant. Place them exactly where the shapes are in the second reference image, at exactly that size and no bigger; use that image only for the layout, not for its flat style. The center of the desk is empty and softly lit, and everything apart from the two props is plain wood that continues to all four edges. Soft 3D clay toy illustration, rounded chunky shapes, smooth matte clay texture, warm honey and cream palette, gentle soft lighting. Same art style, wood, materials and lighting as the first reference image. No text, no writing, no logos, no people, no hands, no characters from existing media."

Round 1 prompt: "A wide view of the top of a light honey wooden study desk, seen from the front and slightly above, soft daylight from the top-left, fine wood grain running from left to right. Only two small props, both standing in the middle band of the image height: a small terracotta pencil cup with three colored pencils, about one third of the way in from the left edge, and a small cream pot with a round green leafy plant, about one third of the way in from the right edge. Each prop is small, less than one tenth of the image width. The center of the desk is empty and softly lit, and everything apart from the two props is plain wood that continues to all four edges. Soft 3D clay toy illustration, rounded chunky shapes, smooth matte clay texture, warm honey and cream palette, gentle soft lighting. Same art style, wood, materials and lighting as the reference image, but this wide layout. No text, no writing, no logos, no people, no hands, no characters from existing media."

### 4.4 Export and check

- WebP, quality 88, at the generated size, to `assets/images/home_scene.webp`, one file with no 2x or 3x variants. It replaces `home_scene.png` in `assets/images/`, `2.0x/` and `3.0x/`.
- Before accepting it, lay the zones of section 4.2 over the candidate and check that both props sit inside them and clear of the toy and the buttons. Then look at it in the app on the narrowest phone and on a tablet held sideways.

## 5. Order of work

1. This brief. Done on 2026-12-18.
2. The 8 pictures: the desk scene first, then the 7 room backgrounds. Claude Code makes them through Asset House while its desktop app is open, in the project `tile_toy_interface`, canvas `backgrounds`. Done on 2026-12-18. For `background_03`, three noon candidates were made and the second, with the lightest desk, was picked; it also shows the desk and its two props at the bottom, which ties the room to Home. The other six had two candidates each; the one with the clearest moment was picked (the thicker mist, the visible sun stripes, the visible rain, the clearer rainbow, the warmer gold, the pinker sunset). After the tint, the darkest pixel under the veil reaches 5.75:1 with `text`; after the sharper export of B13, 5.03:1.
3. Done on 2026-12-18, in one change:
   - The code of section 2, with `assets/images/backgrounds/` added to `pubspec.yaml` and `home_scene.png` removed from its three folders.
   - `pageVeil` in `tokens.json` and `tokens.dart`, and the contrast test.
   - The `text` color for `caption` and `label` text that sits straight on a room background (B11).
   - design-system.md: D4 (one scene and seven room backgrounds), D14, B11 as a rule, section 4.1 (the `page` row and a `pageVeil` row), section 4.2 (`text` on a veiled room background), section 10 (the room backgrounds and their window light), section 13 (Game and Results on the room background) and the open item on the scene in section 14.
   - The spec: the line about the interface art and E6-4.
   - credits.md: a section with the date and prompts, and the `home_scene.png` row and the line about the scene's 1530x2720 originals brought up to date.
   - New store screenshots in `docs/store/screens/`: still to do. The current ones show the earlier plain page and the earlier desk scene.

The code waits for the pictures: no placeholder picture is committed.
