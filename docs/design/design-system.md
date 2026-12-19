# Design system — Tile Toy

Written 2026-12-13. Values live in [tokens.json](tokens.json); this file says how to use them.
Visual preview: a downloaded copy of the page reviewed on 2026-12-13 is in [Tile Toy design system/](Tile%20Toy%20design%20system/README.md). It was built from the tokens and is not edited on its own. Open any `components/<Name>/preview.html` there in a browser; the fonts come from Google Fonts, so it needs a connection. The preview predates the Parking slot (section 5.4), so its shell has no slot.
Related: [../tile-toy-spec.md](../tile-toy-spec.md) (product spec), [../../GLOSSARY.md](../../GLOSSARY.md) (domain terms).

Scope: tokens, components and rules for the toy and the interface of version 1.0, plus the layout of three sample screens (Home, Game, Results). Not included: app icon, store images, sound, haptics.

When this file and the spec disagree about how something looks, this file wins and the spec is corrected.

## 1. Decisions

Agreed with the studio owner on 2026-12-13. The style reference was a screenshot of a cozy casual mobile game; only its general traits are used.

| # | Decision | Reason |
|---|---|---|
| D1 | Cozy casual style: illustrated scene behind a floating interface, cream cards with large corners, rounded bold type in warm brown, raised pill buttons, illustrated icons, a tab bar of rounded tiles. | The owner's chosen reference. |
| D2 | Original art only. No drawing, character, sign or layout is copied from the reference. | The style is a family, not a source. |
| D3 | The plastic toy is the hero, drawn in the same soft material, sitting on the illustrated scene. No mascot in 1.0. | The toy is the product's differentiator; a mascot adds drawing work. |
| D4 | One illustrated scene, seven room backgrounds and 12 illustrated icons are generated with the tool used for puzzle images. Small functional icons use Material rounded icons. The shell is still drawn with CustomPainter. | The style needs volume that code cannot draw cheaply; the shell needs six styles at any size. |
| D5 | Two source files here, plus a visual preview built from them. The preview's downloaded copy is kept beside this file. | The owner judges style by eye, so there must be something to look at. |
| D6 | One theme. Tokens are split by role so a second theme needs no widget change. | A cream interface is a light interface; each theme doubles the contrast work. |
| D7 | Baloo 2, bundled, for all text. | Round and heavy like the reference, and it has Vietnamese glyphs. Fredoka does not. |
| D8 | Material 3 widgets, themed. Custom widgets only for the raised button, the cream card and the tab bar. No Cupertino variant. | One widget set; custom code only where Material cannot produce the look. |
| D9 | Tile Toy has its own palette. The Tile Toy logo appears only in the shareable result image. | The palette comes from the toy. |
| D10 | The "Honey" palette: cream surfaces, cocoa text, honey primary button, leaf green progress. | Cocoa on honey reads at 7.0:1, and honey matches the default Yellow shell. |
| D11 | Six shell styles: plain Yellow, four patterned shells and Transparent. Each has one hand-picked base color; rim, well, highlight and the pattern color are derived from it by one rule. Patterns are painted in code. | A new shell needs one color and one pattern, and no texture image. |
| D12 | Cards have a 24 px radius. Buttons and chips are pills. A button is raised by a 4 px darker bottom edge. Only cards, Level thumbnails and stars cast a soft shadow. | The shape language of the reference. |
| D13 | A five-tile tab bar: Home, Journey, Daily, Photos, Toy Box. Shop and Settings are icons at the top of Home. The bar is hidden on the Game screen. | Every mode is one tap away. This replaces the spec's mode cards. |
| D14 | The scene is the top of a wooden study desk and appears on Home only. Every screen, Game and Results included, shows the room background of the day, blurred under a cream veil ([backgrounds.md](backgrounds.md), B1, which on 2026-12-18 replaced the plain page of Game and Results). | Keeps the spec's wooden table; the room makes the app one place, and the blur and the veil keep the board clear. |
| D15 | The image covers the whole tile face. Tiles have a slight radius, a 1 px light top edge and dark bottom edge, and a 3 px gap. The preview keeps a red frame. | Reads as molded plastic; the red frame is the toy's own mark. |
| D16 | Fourteen components, listed in section 9. | Enough for every 1.0 screen in the spec. |
| D17 | The interface bounces; the toy does not. No confetti. With "reduce motion" on, movement becomes a fade. | A bouncing tile would stop feeling like hard plastic. |
| D18 | Text contrast at least 4.5:1, touch targets at least 48 px, text scaling capped at 1.3×, color never the only signal. | Readability baseline. |
| D19 | On a tablet in landscape the tab bar becomes a rail on the left. | The spec puts the board on the left and controls on the right. |

## 2. Principles

1. **The toy is the hero.** The interface frames it and never competes with it for gloss or color.
2. **Warm and soft.** Cream, cocoa and honey. No pure white, no pure black, no grey.
3. **Chunky and touchable.** A control looks like something you can press, and is at least 48 px.
4. **The interface bounces, the toy does not.** Cards pop and buttons sink; tiles slide and stop like hard plastic.
5. **Original art only.** Every illustration is made for Tile Toy.

## 3. Token structure

```
primitive.color.*   raw palette (cream, cocoa, honey, leaf, red, plastic)
role.*              interface roles: page, card, text, primary, progress, danger, ...
toy.*               shell styles and rule, tile, preview
font, type          family and six text styles
space, radius, size, border, shadow
motion              durations and curves
layout              breakpoints and limits
```

Rules:

- Widgets read `role`, `toy` and the scales. They never read `primitive`.
- The Dart theme is typed by hand from `tokens.json`. There is no generator.
- `px` is one Flutter logical pixel. Colors with 8 hex digits carry alpha.

## 4. Color

### 4.1 Interface roles

| Role | Value | Use |
|---|---|---|
| `page` | `#F4EBD6` | Under the room background until it is decoded; the share image |
| `pageVeil` | `#F4EBD6` at 60% | Veil over the room background |
| `card` | `#FFF9EA` | Cards, dialogs, sheets, tab tiles |
| `text` | `#4A3626` | Titles and body text |
| `textMuted` | `#6F5B47` | Secondary text, chip text, inactive tab labels |
| `outline` | `#E8DBC0` | Card border, dividers |
| `primary` / `primaryEdge` | `#F6C445` / `#D99E1B` | Primary button face and its bottom edge |
| `onPrimary` | `#4A3626` | Text and icons on `primary` |
| `secondary` / `secondaryEdge` | `#FFF9EA` / `#D9CBAA` | Secondary button face and edge |
| `disabled` / `disabledEdge` / `onDisabled` | `#EADFC6` / `#D9CBAA` / `#B5A58C` | Disabled button |
| `progress` / `track` | `#7CC46A` / `#EADFC6` | Progress bar fill and track |
| `chip` / `onChip` | `#EADFC6` / `#6F5B47` | Pill labels |
| `selected` / `selectedEdge` | `#FCEBB0` / `#F6C445` | Selected tab tile, selected shell swatch |
| `danger` / `dangerEdge` / `onDanger` | `#C0392B` / `#962B20` / `#FFF9EA` | Destructive confirm button only |
| `star` / `starEdge` / `starEmpty` | `#F6C445` / `#D99E1B` / `#EADFC6` | Star rating |
| `scrim` | `#4A3626` at 40% | Behind dialogs and sheets |
| `shadow` | `#4A3626` at 12% | Card shadow |

Rules: at most one primary button per screen. `danger` is never used for decoration or for a wrong move.

### 4.2 Contrast

WCAG 2 ratios, computed on 2026-12-13. Target: 4.5:1 for text.

| Pair | Ratio |
|---|---|
| `text` on `page` | 9.6 |
| `text` on `card` | 10.8 |
| `onPrimary` on `primary` | 7.0 |
| `text` on `selected` | 9.6 |
| `textMuted` on `card` | 6.1 |
| `textMuted` on `page` | 5.4 |
| `onChip` on `chip` | 4.9 |
| `textMuted` on `selected` | 5.4 |
| `onDanger` on `danger` | 5.2 |
| `text` on a room background under `pageVeil` | 5.0 at its darkest pixel |

Text that sits straight on a room background is in `text`, never `textMuted`; text on cards, chips and buttons keeps its colors ([backgrounds.md](backgrounds.md), B11). `test/room_background_test.dart` checks `text` against every pixel of every room background under the veil.

Known exceptions:

- `progress` on `track` is 1.6:1. A progress bar therefore always carries a number, such as "2/3".
- `primary` on `card` is 1.6:1. A button is recognized by its label and its edge, not by its fill.
- `onDisabled` on `disabled` is 1.8:1, as disabled controls are exempt.

## 5. The toy

### 5.1 Shells

Each shell has one base color. The others are derived: `rim` is the base darkened 18%, `well` (the floor under the tiles) is the base darkened 32%, `highlight` is the base lightened 45%, and the pattern color is the base lightened 25%. Darken and lighten mix each sRGB channel toward 0 or 255.

| Shell | Pattern | Base | Rim | Well | Highlight | Tile face on well |
|---|---|---|---|---|---|---|
| Yellow | none | `#F7C948` | `#CBA53B` | `#A88931` | `#FBE19A` | 3.3 |
| Polka dots | dots | `#F59BB7` | `#C97F96` | `#A7697C` | `#FAC8D7` | 4.2 |
| Stripes | diagonal stripes | `#6DB7F2` | `#5996C6` | `#4A7CA5` | `#AFD7F8` | 4.4 |
| Checks | checks | `#8CCB6B` | `#73A658` | `#5F8A49` | `#C0E2AE` | 4.0 |
| Waves | waves | `#F6A15A` | `#CA844A` | `#A76D3D` | `#FACBA4` | 4.2 |
| Transparent | none | `#E3F0F2` at 55% | `#BAC5C6` | `#848B8C` | `#F0F7F8` | 3.4 |

The Transparent shell overrides its well, because the rule gives 2.5:1 against the tile face.

Drawing rules:

- Body: the base color, corner radius 10% of the shell width, a rim line in `rim`.
- Pattern: painted in the pattern color over the whole face, repeating every 8.5% of the shell width, so it scales with the shell. The rim line stays solid, a plain plate in the base color sits under the label, and the highlight band and scratches paint on top.
- One soft highlight band in `highlight` near the top-left corner. No second light source.
- The embossed "TILE TOY" label and the key-ring loop use `rim` and `highlight` only. They sit clear of the Parking slot (section 5.4).
- Optional scratches stay, at low opacity, as the spec describes.

### 5.2 Tiles

- The image covers the whole tile face. An empty or face-down tile is `#FFFDF6`.
- Corner radius is 8% of the tile width. The gap between tiles is 3 px and shows the well.
- A 1 px light line on the top edge and a 1 px dark line on the bottom edge give the tile depth.
- Each tile is offset by up to 1 px, chosen once per game, as the spec describes.
- A hinted tile blinks with a `primary` outline. A tile that cannot move bumps 4 px and returns.
- While a finger is down, the tile sinks: it shrinks by 6% of its width around its center and its two edge lines swap, so the dark one is on top. A dragged line sinks together. This is on while playing and off on Home and on the share card.

### 5.3 Preview

A small square in the shell's top-left corner with a 3 px `#E5533D` frame. The frame color is decorative: on the Yellow shell it reaches only 2.4:1, and nothing depends on it.

Tapped, it opens enlarged: the largest square that fits, `thumb` radius, in a 6 px `card` frame, with a Close button above its top-right corner. Its backdrop is `#4A3626` at 80%, darker than the dialog `scrim`, so the picture stands out.

### 5.4 The Parking slot

The Parking slot holds the Parked tile, the picture's top-right piece, like the real toy. The shell's lengths are fractions of its width. They live in the shell's own code, not in the tokens, because nothing else reads them.

- The Parking slot is a recess directly above the last column. It holds one tile with the same margin the tiles have from the well's edge, so its size follows 3x3, 4x4 and 5x5. It runs straight into the well: well and slot are one shape in the `well` color, every corner rounded like the well's, including the inside corner where they meet.
- At every board size the Parking slot overlaps neither the embossed "TILE TOY" label, nor the key-ring loop, nor the preview picture. It keeps the shell's padding from the top edge and stays clear of the half of the loop that shows through the Transparent shell. The 3x3 slot is the tallest, and it sets one shell height for every size: 1.36 times the width, loop included.
- The key-ring loop stays at the top right, above the slot.
- The label is two lines (TILE over TOY), each 7.5% of the shell width in size, with a line height of 1 and letter spacing of 1% of the width. It sits beside the preview, level with the preview's center, in the space the 3x3 slot leaves, so it stays in the same place at every size.
- The Parked tile is drawn like any tile: plastic edges, the same offset of up to 1 px, and its corner number when Tile numbers is on. While the top-right cell is empty, a tap or drag on it slides it down into that cell (`slide`), and another slides it back up. Neither is a Move, and while it is down no other tile moves. Otherwise a tap or drag on it bumps 4 px and gives the stuck vibration, like a tile out of line.
- The win sequence: the Parked tile slides from the slot into the top-right cell (`slide`), then the gaps close (`winClose`). With reduced motion the Parked tile is in place at once.
- Home shows the unfinished Game on the Continue card as it was left: its board size, its tiles and its picture, with the Parked tile wherever it waits. Without one, Home shows the toy at rest: a 4x4 board with the full picture, the Parked tile home, the gaps open and the Parking slot empty. Results shows the solved picture and an empty Parking slot.

## 6. Typography

Baloo 2, bundled as an asset in weights 500, 600 and 700 (SIL Open Font License).

| Style | Size / line height | Weight | Use |
|---|---|---|---|
| `display` | 32 / 40 | 700 | Results headline |
| `title` | 24 / 32 | 700 | Screen titles, counters |
| `heading` | 20 / 28 | 700 | Card titles |
| `body` | 16 / 24 | 500 | Body text, button labels (at 700) |
| `label` | 14 / 20 | 600 | Tab labels, chips |
| `caption` | 13 / 18 | 500 | Hints, secondary lines |

Rules:

- Sentence case everywhere. No all-caps except the embossed "TILE TOY" label on the toy.
- The move counter and the clock use the font's tabular figures (`tnum`), so the number does not shift while it changes.
- Text follows the device text size up to 1.3×, then stops growing.

## 7. Space, shape and depth

- **Spacing** uses a 4 px grid: 4, 8, 12, 16, 20, 24, 32, 40, 48. Card padding is 16; the gap between cards is 16; screen margin is 16.
- **Radius**: thumbnails 16, tab tiles 20, cards 24, sheets 28, buttons and chips fully round.
- **Depth**: a card has a 1 px `outline` border and one shadow (0, 4, blur 12, `shadow`). A button has no shadow; its 4 px bottom edge gives it height. A Level thumbnail has a 3 px `card` frame and a soft shadow (0, 3, blur 8, `shadow`); a star has a small one below it (0, 2, blur 2, 35% `#4A3626`). Nothing else casts a shadow.
- **Sizes**: button 48 high plus the edge, small button 40, illustrated icon 40 (28 inline), Material icon 24, tab bar 72, progress bar 12, chip 24 with a 16 icon.

## 8. Navigation and layout

- A tab bar of five rounded tiles sits at the bottom: Home, Journey, Daily, Photos, Toy Box. The selected tile is `selected` with a 2 px `selectedEdge` border; the others are `card`.
- Shop and Settings are icon buttons at the top of Home.
- The Game screen hides the tab bar. Results shows it again only after the player leaves.
- Content is centered with a maximum width of 560 px.
- A tablet is a device whose shortest side is at least 600 px. In landscape at 840 px or wider, the tab bar becomes a vertical rail on the left, the board takes the full height, and the controls form a column on the right.

## 9. Components

| Component | Anatomy | Rules |
|---|---|---|
| Button | Pill face, 4 px bottom edge, label in `body` at 700 | Variants: primary, secondary, danger, disabled. Pressed: the face moves down 4 px and the edge disappears. One primary per screen. |
| Icon button | 48 px round `card` face with a Material rounded icon, or the illustrated Shop icon | Back, close, settings, pause, share, shop. Always has a text label for screen readers. |
| Card | `card` fill, `outline` border, radius 24, shadow, padding 16 | Title in `heading`. Never nested inside another card. |
| Chip | Pill, `chip` fill, text in `label` | Short status only, such as "3-day streak". Not tappable. |
| Progress bar | 12 px pill track with a `progress` fill | Always followed by a number. |
| Star row | Three illustrated stars | Earned stars are `star` with `starEdge`; missing ones are `starEmpty`. The count is also announced as text. |
| Tab bar | Five tiles, each an illustrated icon over a `label` | See section 8. |
| Counter | `card` pill with a small icon and a number in `title` | Moves and time on the Game screen. Tabular figures. |
| Level tile | Square thumbnail, radius 16, star row below | Locked: the thumbnail is dimmed to 40% and shows the lock icon. |
| Calendar day | Round cell with the day number | Solved: that day's thumbnail. Frozen: the freeze icon. Missed: empty `track` circle. Today: `selectedEdge` ring. |
| Shell swatch | 48 px round swatch in the shell's base color with its pattern, four repeats across | Selected: `selectedEdge` ring. Locked: lock icon and the unlock condition below. The shell's name is always shown. |
| Dialog | `card` sheet, radius 28, over `scrim` | At most two buttons; the primary one on the right. |
| Tip bubble | Small `card` pill with a tail | The First Game and anti-frustration tips. One at a time. |
| Toast | `text` fill pill with `card` text, bottom of the screen | One line, disappears after 3 seconds, never blocks input. |

## 10. Illustrations and icons

One scene: the top of a wooden study desk in soft daylight, with room in the middle for the toy. It appears on Home only and fades out at the bottom, where the cards begin on the room background.

Seven room backgrounds: the study room behind that desk at seven moments of the day and weather, one per day in turn, lightly blurred and tinted toward the color of their moment. Their light comes from the window, not from the top-left; the veil keeps the difference quiet. Brief and rules: [backgrounds.md](backgrounds.md).

Twelve illustrated icons, drawn with volume and a soft top-left light, on a transparent background: Home, Journey, Daily, Photos, Toy Box, Shop, star, Hint, Undo, Streak, Streak freeze, lock.

Rules:

- All illustrations share one light direction (top-left), the palette of section 4, and no outline stroke.
- They are generated with the tool used for puzzle images, and each one is recorded in the credits file with its prompt.
- Every other icon is a Material rounded icon in `text` or `textMuted`.
- No third-party characters, brands or copied artwork.

## 11. Motion

| Token | Duration | Curve | Use |
|---|---|---|---|
| `press` | 80 ms | easeOut | Button face sinks 4 px |
| `slide` | 120 ms | easeOutCubic | A tile slides one cell and stops. No overshoot. |
| `fade` | 150 ms | easeOut | Fades, and every replacement under "reduce motion" |
| `snapBack` | 160 ms | easeOutCubic | A dragged line returns when released before halfway |
| `tilePressIn` | 60 ms | easeOutCubic | A tile sinks under the finger |
| `tilePressOut` | 140 ms | easeOutCubic | A tile rises when the finger lifts |
| `pop` | 250 ms | easeOutBack | Cards, dialogs and tip bubbles appear with a small overshoot |
| `winClose` | 300 ms | easeOutCubic | The gaps between tiles close when the puzzle is solved |
| `starStagger` | 120 ms | — | Delay between stars appearing on Results |
| `hintBlink` | 600 ms | — | One blink cycle of a hinted tile |
| `pointerTap` | 1000 ms | easeInOut | One tap of the hand that points at the next tile in the First Game |
| `wiggle` | 600 ms | easeInOut | The Shop icon tilts left, right and back once, when Home opens |

Rules: nothing moves unless the player caused it, except the hint blink, the First Game's hand and the Shop icon's wiggle. Under "reduce motion" all three stand still. The wiggle plays at most once a Session and never for the Full Version. There is no confetti. When the device asks for reduced motion, `pop`, `press` and `starStagger` become a `fade`, and `slide` stays, because it shows what happened on the board. A tile sinks and rises at once, with no animation.

## 12. Accessibility

- Text meets 4.5:1. The exceptions are listed in section 4.2.
- Every control is at least 48 px. Tiles are exempt: on the smallest supported phone a 5x5 tile is still above 48 px.
- Color is never the only signal: stars have a shape and a count, a shell has a name, progress has a number, a frozen day has an icon.
- Every illustrated icon and icon button has a text label for screen readers.
- Text scales with the device up to 1.3×.

## 13. Sample screens

Three screens, built only from the components above. The downloaded preview has a page for each: `ScreenHome`, `ScreenGame`, `ScreenResults`.

- **Home**: the scene with the toy on top, Shop and Settings icon buttons above it; below, a Continue card when a game is unfinished, a Daily card with the streak chip, and a Journey card with a progress bar; the tab bar.
- **Game**: Moves and Time counters and a pause icon button on top; the toy in the middle on the room background; Undo and Hint buttons below, the Hint button with its remaining count.
- **Results**: the solved toy, the star row, moves and time, then Next as the primary button and Retry, Share and Home as secondary ones.

## 14. Open items

- [x] Home layout: "Desk and cards" (the scene with the toy on top, then a scrolling list of cards), chosen on 2026-12-13 over a single-screen layout and a tile grid. The three-variant prototype is kept on the `prototype/home-layout` branch. Until the Continue, Daily and Journey features exist, the card list holds only Quick play.
- [ ] Exact layout of the Game and Results screens: review by eye in the running app.
- [ ] Type and spacing values are a first proposal; adjust after seeing them in the running app.
- [x] Baloo 2 is bundled in `assets/fonts/` in weights 500, 600 and 700. Checked on 2026-12-13: all three files have the `tnum` feature and the Vietnamese glyphs.
- [x] The scene, the seven room backgrounds and the 12 icons are made; see the [credits](../credits.md). The desk scene was made again on 2026-12-18 for the 320 px strip of Home ([backgrounds.md](backgrounds.md), section 4).
