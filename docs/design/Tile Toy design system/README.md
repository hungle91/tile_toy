# Tile Toy

Tile Toy is a sliding tile puzzle app styled as the plastic 15-puzzle toy from childhood. This is its design system for version 1.0: a warm, soft, cozy interface that frames one glossy plastic toy.

This page is a preview. The source of truth is `docs/design/design-system.md` and `docs/design/tokens.json` in the `tile_toy` repository. Change those files first, then update this page from them.

## Principles

1. **The toy is the hero.** The interface frames it and never competes with it for gloss or color.
2. **Warm and soft.** Cream, cocoa and honey. No pure white, no pure black, no grey.
3. **Chunky and touchable.** A control looks like something you can press, and is at least 48px.
4. **The interface bounces, the toy does not.** Cards pop and buttons sink; tiles slide and stop like hard plastic.
5. **Original art only.** Every illustration is made for Tile Toy.

## Content fundamentals

- Sentence case everywhere. The only all-caps text is the embossed "TILE TOY" label on the toy.
- Short and friendly. Buttons are one or two words with the verb first: "Play", "Next", "Undo".
- Nothing punishes. A tile that cannot move bumps; no red, no error text.
- A progress bar always carries a number, such as "2/3".
- Vietnamese and English are both first-class. Every text style must render Vietnamese diacritics.

## Visual foundations

**Color.** Interface code reads role tokens. `page` and `card` are the two surfaces. `text` and `text-muted` are the two text colors. `primary` with `primary-edge` is the one call to action on a screen, with `on-primary` text. `progress` on `track` shows progress. `selected` with `selected-edge` marks the active tab. `danger` is only for a destructive confirm button.

**Type.** Baloo 2 in weights 500, 600 and 700, in six styles: `display`, `title`, `heading`, `body`, `label`, `caption`. The move counter and the clock use the font's tabular figures, so the number does not shift while it changes.

**Shape.** Cards use `radius-card`. Buttons, chips and counters are pills. A button is raised by a 4px bottom edge in its edge color; pressing it sinks the face by 4px.

**Depth.** Only cards and tip bubbles cast `shadow-card`. Nothing else has a shadow.

**Space.** A 4px grid. Card padding, card gap and screen margin are all `space-4`.

**Motion.** Interface elements pop in over 250ms with a small overshoot, and buttons sink in 80ms. A tile slides one cell in 120ms and stops with no overshoot. A tile sinks in 60ms under the finger and rises in 140ms. There is no confetti. With reduced motion on, pops become fades and the tile slide stays.

## The toy

Each shell has one hand-picked base color (`shell-yellow`, `shell-pink`, `shell-blue`, `shell-green`, `shell-orange`, `shell-transparent`). Its `-rim` is the base darkened 18%, its `-well` the base darkened 32%, its `-highlight` the base lightened 45%. The transparent shell overrides its well to stay readable.

The image covers each tile face. Tiles have a slight radius, a light top edge, a dark bottom edge and a 3px gap that shows the well. The preview picture keeps a `preview-frame` red border, the toy's own mark.

## Iconography

Twelve illustrated icons with volume and a soft top-left light: Home, Journey, Daily, Photos, Toy Box, Shop, star, Hint, Undo, Streak, Streak freeze, lock. They are not made yet, so previews on this page show a dashed placeholder square where one belongs.

Every other icon is a Material Symbols Rounded icon in `text` or `text-muted`.

One illustrated scene, the corner of a wooden study desk, appears on Home only. Previews show a flat stand-in.

## Accessibility

- Text meets 4.5:1 on the surfaces named in each token's note.
- Every control is at least 48px.
- Color is never the only signal: stars have a count, shells have a name, progress has a number, a frozen day has an icon.
- Text follows the device text size up to 1.3 times.
