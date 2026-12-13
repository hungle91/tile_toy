# Plan: move to the parking slot board

Status: issues created 2026-12-13 as #49 (parent) and #50 to #56 (P = #49, S1 = #50, S2 = #51, S3 = #52, S4 = #53, S5 = #54, S6 = #55, S7 = #56). No code changed yet. This file lists what must change and keeps the issue drafts as created. They come before every other open issue.

## The toy we copy

The real toy has a full N×N grid of tiles with nothing missing, plus one **parking slot** outside the grid, directly above the top-right cell. The spec today describes the classic 15-puzzle instead: N²−1 tiles and an empty space inside the grid, in the bottom-right corner when solved.

### What the slot really does

The slot touches only the top-right cell. Whenever the slot is empty the grid is full, so the only legal Move is pushing the top-right tile back up. So the tile in the slot never changes: it is always the picture's top-right piece. The game is therefore exactly the classic sliding puzzle with one difference: **the empty space rests at the top-right cell (index `size - 1`), not the bottom-right one**, and the missing piece waits in the slot instead of vanishing.

This means `BoardState` stays an N×N board. The slot is display, not board state. A model with N²+1 cells would add rules and give the same play.

### Decisions (owner, 2026-12-13)

1. **The last step happens on its own.** When every grid tile is home, the parked tile slides from the slot into the top-right cell with the snap, then the win follows. It is not a Move. Solver, Par, Undo and Hint count as they do today.
2. **A Puzzle starts with the tile already parked.** The starting board is the shuffled board, with the top-right piece in the slot. The player never pushes it up.
3. **The parked tile is not interactive.** A tap on it gives the same bump and stuck vibration as a tile out of line.
4. **Shuffle version 2 replaces version 1 outright.** Nothing has shipped (no store release, no tag, internal testing #48 still open), so version 1 is retired rather than kept. _This contradicts ADR 0001 ("old versions must keep working"). It is acceptable only because no Puzzle has reached a player. ADR 0002 records it._
5. **Two Blanks (1.2) is an open question.** Two empty spaces don't map onto one slot. Decide before 1.1 design work starts. Until then the spec marks it as needing a redesign.

## What changes

### puzzle_core

| File | Change |
| --- | --- |
| `lib/src/board.dart` | `blank` becomes `size - 1` (the top-right piece's id marks the empty space). `BoardState.solved` puts the empty space at cell `size - 1`. `fromTiles` finds it by that value. Tile `i` still belongs at cell `i`, so `isSolved`, `slide`, `slideLength` and `manhattanDistance` keep their code. Doc comments change. |
| `lib/src/shuffle.dart` | `shuffleVersion = 2`. The walk and the reseed rule keep their code. They start from the new solved board, so every result changes. Doc comment points at ADR 0002. |
| `lib/src/game.dart` | No logic change. `Game.fromJson` already rejects any other `shuffleVersion`. |
| `lib/src/solver.dart` | `_isSolvable`, IDA*'s `_homeInLine` (`tile < cells - 1`) and `_RowByRow`'s corner mapping all assume the empty space rests at the last cell. Leave them alone and wrap both public solvers: flip the board top to bottom with `f(cell) = (size - 1 - cell ~/ size) * size + cell % size`, solve, then map each cell of the solution back through `f`. `f` sends cell `size - 1` to the last cell and is its own inverse, so the flipped board is `[for c in cells: f(tiles[f(c)])]`. Side effect: the row-by-row solver now fills the **bottom row and the left column** first. |
| `lib/src/daily.dart` | No change. Every Daily Puzzle changes through the Shuffle. |
| `test/shuffle_test.dart` | New golden vectors for version 2. The local `isSolvable` measures the empty space's distance from the bottom-right corner; change it to the top-right corner. |
| `test/board_test.dart`, `game_test.dart`, `solver_test.dart`, `daily_test.dart` | Expected boards use the old blank value and position. `korfBoard` and other fixed 4x4 boards need to go through `f` (or be rewritten) so their known optimal lengths still hold. |

### App

| File | Change |
| --- | --- |
| `lib/core/progress/save_service.dart` | **Bug that blocks the version bump.** `_decode` calls `_checked` (via `Game.fromJson`) on every unfinished Game inside one `try`. One unreadable Game throws `FormatException`, so the whole save returns `null`. The `.bak` copy fails the same way, and the player loses every star, Streak and shell. Fix: drop an unreadable unfinished Game on its own and keep the rest of the save. Needed before any `shuffleVersion` change, now or later. |
| `lib/features/board/board_view.dart` | The painter hard-codes `blank = size * size - 1` and fades that piece in on a win. New behavior: the canvas covers the grid plus the slot cell above the last column. The parked tile is drawn in the slot (with its corner number when Tile numbers is on). On a win it slides from the slot into the corner, and then the gaps close. With reduced motion it jumps straight there. `_cellAt` and the tap code know the slot: a tap there bumps. `_cellOrigin` and the sizing take the extra row into account. |
| `lib/features/shell/toy_shell.dart` | `_ShellGeometry` gets the slot: a recess in `well` color above the last column, one cell wide (cell = well side / size, so its size follows 3x3, 4x4 and 5x5). It joins the well like the real toy. `ToyShell` needs the board size and gives the board a rect that covers well plus slot. The label and loop move: at 3x3 a cell is about 0.29 of the shell width, so the slot overlaps today's "PUZZLE" label (center 0.6w, about 0.45w wide) and nearly reaches the key-ring loop and the top edge. `heightRatio` may need to grow. |
| `lib/features/game/game_screen.dart`, `results_screen.dart`, `home/home_screen.dart` | Pass the board size to `ToyShell`. Home shows `BoardState.solved(4)`: the full picture and an empty slot. Check the tablet landscape layout still fits the board at full height. |
| `lib/features/game/game_controller.dart` | No logic change: the win is still `board.isSolved`. Hints keep calling `solveOptimal` and `solveRowByRow`. |
| `assets/levels/stage_1.json`, `stage_2.json`, `stage_3.json` | Regenerate with `tool/generate_levels.dart`: seeds (only seeds the Shuffle keeps) and Par change. Stage 2 runs IDA* for up to a minute per Level. |
| `test/app_test.dart`, `board_view_test.dart`, `game_controller_test.dart`, `level_test.dart`, `generate_levels_test.dart`, `save_service_test.dart` | Expected boards and blank positions follow the core. `level_test` pins `seed: 701765975`. `generate_levels_test` checks that the JSON matches the tool output. |
| `docs/design/tokens.json` + `lib/app/theme/tokens.dart` | New shell geometry tokens (slot inset, label size and position) if the shell values move into tokens. Change both files together. |

### Docs

| File | Change |
| --- | --- |
| `docs/tile-toy-spec.md` | Intro ("16-piece plastic toy"). Core gameplay, Board: full N×N picture, the parking slot, the empty space rests at the top-right, the goal state. End of a game: the parked tile slides home, then the snap. Shell visuals: the slot. Anti-frustration tip: "solve the bottom row and the left column first", to match the solver. Challenge: Memory (the parked tile is face down too), Rotate (the parked tile is always at 0° and can't be rotated), Beat the Clock ("tiles in place" counts grid tiles only), Two Blanks marked as needing a redesign. Module table row for `puzzle_core/board`. Leave the historical epic tables alone. |
| `GLOSSARY.md` | Add **Parking slot** (the cell outside the grid, above the top-right cell; _avoid_: free cell, spare cell, hole) and **Parked tile** (the top-right piece while it waits in the Parking slot). Slide: "toward the empty space" stays true. The intro says "15-puzzle"; make it "sliding tile toy". |
| `docs/adr/0002-parking-slot-and-shuffle-version-2.md` | New. Why the empty space rests at the top-right, why version 1 is retired instead of kept (nothing shipped), and the flip used by the solver. Points back at ADR 0001. |
| `docs/design/design-system.md` | Shell section: slot recess, label and loop placement, the parked tile's look, the win sequence (slide in, then close gaps). |
| `README.md`, `CLAUDE.md` | "plastic 15-puzzle toy" wording. CLAUDE.md: the Shuffle rule now names ADR 0002 too. |

## New issues

One new parent issue holds seven sub-issues. Every open `ready-for-agent` issue that touches the board waits on it (see the next section). Order and blockers:

```
P  Parking slot board (parent)
├─ S1 Spec, glossary and ADR 0002 ............ no blocker
├─ S2 Save keeps progress past a bad Game ..... no blocker
├─ S3 Empty space rests at the top-right ...... blocked by S1, S2
├─ S4 Solvers solve toward the top-right ...... blocked by S3
├─ S5 Regenerate Journey Levels ............... blocked by S4
├─ S6 Shell with the parking slot ............. blocked by S1
└─ S7 Board draws the Parked tile ............. blocked by S3, S6
```

S1 and S2 can run in parallel. After S3 lands, S4 and S6 can run in parallel.

### P: Parking slot board

Labels: none (parent, like #1 to #10).

```
## What to build

The board works like the real toy: a full N×N picture with nothing missing, plus a parking slot above the top-right cell. The top-right piece waits in the slot while the player solves the rest. The empty space now rests at the top-right cell instead of the bottom-right one.

Plan and impact list: docs/parking-slot-plan.md.

Every open issue that touches the board, the shell or Journey waits on this one.

## Sub-issues

S1 to S7, in the order listed in the plan.

## Supersedes parts of

#11, #14, #15, #16, #17, #18, #19, #20, #22, #33 (closed). They stay closed; their code changes under the sub-issues.
```

### S1: Spec, glossary and ADR 0002 for the parking slot

Labels: `ready-for-agent`. Parent: P.

```
## What to build

The docs describe the parking slot board before any code changes, so every later issue builds on the same words.

## Acceptance criteria

- [ ] The spec's Core gameplay describes a full N×N picture, the Parking slot above the top-right cell, the empty space resting at the top-right cell, the Parked tile sliding home on its own when every other tile is home (not a Move), and a Puzzle that starts with the tile already parked.
- [ ] The spec's shell section, anti-frustration tip ("bottom row and left column first"), Memory, Rotate and Beat the Clock rules follow the slot. Two Blanks is marked as needing a redesign before 1.1 design work starts.
- [ ] GLOSSARY.md defines Parking slot and Parked tile, and drops "15-puzzle".
- [ ] docs/adr/0002-parking-slot-and-shuffle-version-2.md records the decision, that Shuffle version 1 is retired without being kept because no Puzzle has shipped, and the top-to-bottom flip the solvers use.
- [ ] design-system.md describes the slot recess, the label and loop placement and the win sequence.
- [ ] README and CLAUDE.md wording follows.

## Suggested agent

Model: Sonnet · Effort: medium
```

### S2: A save with an unreadable unfinished Game keeps the rest of the progress

Labels: `ready-for-agent`. Parent: P.

```
## What to build

Today one unfinished Game that fails `Game.fromJson` (for example an older `shuffleVersion`) makes `SaveService._decode` return null for the whole file. The `.bak` copy fails the same way, and the player starts over with no stars, Streak or shells. Such a Game should be dropped on its own.

## Acceptance criteria

- [ ] An unfinished Game that fails to load is left out. Every other part of the save loads.
- [ ] A test saves a Game, rewrites its `shuffleVersion` to an unknown value, reloads, and finds the stars, Streak, shells and other Modes' Games intact, with that Mode showing no unfinished Game.
- [ ] A save that is malformed elsewhere still falls back to `.bak` as before.

## Suggested agent

Model: Sonnet · Effort: low
```

### S3: The empty space rests at the top-right cell (Shuffle version 2)

Labels: `ready-for-agent`. Parent: P. Blocked by S1, S2.

```
## What to build

In puzzle_core the solved board has its empty space at cell `size - 1`, the top-right one, and the value `size - 1` marks it. The Shuffle walks from that board and becomes `shuffleVersion` 2. Version 1 is removed (ADR 0002).

## Acceptance criteria

- [ ] `BoardState.blank == size - 1`, and `BoardState.solved(n).blankIndex == n - 1`. Tile `i` still belongs at cell `i`.
- [ ] `shuffleVersion == 2`. New golden vectors are checked in. The walk order and the reseed rule are unchanged apart from the starting board.
- [ ] 10,000 seeds per size give solvable boards that are not solved (parity measured from the top-right corner).
- [ ] A Game saved under version 1 fails `Game.fromJson`, and the app drops it (S2).
- [ ] `dart analyze` and `dart test` pass in packages/puzzle_core. App tests that pin boards are updated, except the solver ones (S4) and the Level JSON (S5).

## Suggested agent

Model: Opus · Effort: medium
```

### S4: Solvers and Hints solve toward the top-right empty space

Labels: `ready-for-agent`. Parent: P. Blocked by S3.

```
## What to build

`solveOptimal` and `solveRowByRow` assume the empty space rests at the last cell. They keep their search code and gain a top-to-bottom flip: flip the board, solve, map each solution cell back. Hints work unchanged on top of them.

## Acceptance criteria

- [ ] Both solvers return solutions that solve boards from the new Shuffle, at 3x3, 4x4 and 5x5.
- [ ] 3x3 solutions are still optimal: the breadth-first check in solver_test agrees on every 3x3 board.
- [ ] The known 4x4 boards in solver_test keep their known optimal lengths, after going through the flip.
- [ ] Unsolvable boards still return null.
- [ ] Hint tests in test/game_controller_test.dart pass. A 4x4 Hint still answers within `AppConfig.hintTimeLimit` or falls back.

## Suggested agent

Model: Opus · Effort: medium
```

### S5: Regenerate the Journey Levels for Shuffle version 2

Labels: `ready-for-agent`. Parent: P. Blocked by S4.

```
## What to build

Every Level's board and Par changed with the Shuffle. Run tool/generate_levels.dart again and check the result in.

## Acceptance criteria

- [ ] stage_1.json, stage_2.json and stage_3.json are regenerated. Ids, image ids, sizes and Shuffle lengths are unchanged. Seeds and Par are new.
- [ ] The tool reports no Level whose Par fell back to its Shuffle length, or the Levels that did are listed in the PR.
- [ ] level_test and generate_levels_test pass with the new files.

## Suggested agent

Model: Sonnet · Effort: low
```

### S6: The shell has a parking slot

Labels: `ready-for-agent` (owner reviews the look). Parent: P. Blocked by S1.

```
## What to build

The plastic shell gets a recess above the last column for the Parked tile, like the real toy, and the label and key-ring loop make room for it.

## Acceptance criteria

- [ ] `ToyShell` takes the board size. The slot is one cell wide and one cell tall (cell = well side ÷ size), sits above the last column and joins the well, in `well` color.
- [ ] At 3x3, 4x4 and 5x5 the slot overlaps neither the label, nor the loop, nor the preview, and keeps the shell's padding from the top edge. `heightRatio` grows if it has to.
- [ ] `ToyShell` gives its board child a rect that covers well and slot.
- [ ] Any new value lives in docs/design/tokens.json and lib/app/theme/tokens.dart together. The design system's shell section matches.
- [ ] Every shell color, including Transparent, looks right. Screenshots at each size are in the PR.

## Suggested agent

Model: Opus · Effort: high
```

### S7: The board draws the Parked tile and slides it home on a win

Labels: `ready-for-agent`. Parent: P. Blocked by S3, S6.

```
## What to build

BoardView draws the grid and the slot. The top-right piece sits in the slot while playing. When the board is solved it slides into the corner, then the gaps close and Results follows, as today.

## Acceptance criteria

- [ ] While playing, the Parked tile shows in the slot with the plastic edges, the jitter, and its corner number when Tile numbers is on.
- [ ] A tap or drag on the Parked tile moves nothing and bumps it with the stuck vibration. No Move is counted.
- [ ] On a win the Parked tile slides into the top-right cell (`AppMotion.slide`), then the gaps close (`AppMotion.winClose`). With reduced motion it is in place at once.
- [ ] Home shows the solved toy: full picture, empty slot. Results shows the same.
- [ ] Undo, Hint blink, drag, swipe and restore after an app kill work as before.
- [ ] The tablet landscape layout still fits the board at full height.
- [ ] board_view_test covers: the Parked tile is drawn, a tap on it is stuck, and the win slides it home.

## Suggested agent

Model: Opus · Effort: high
```

## Review of the open issues

| Issue | Change |
| --- | --- |
| #30 Guided first game | Add "Blocked by S4, S7". The pointer never points at the slot. The win shows the Parked tile sliding home. A 3x3 shuffled 6 Moves still works. |
| #31 Anti-frustration tips | Add "Blocked by S4". Tip text: "solve the bottom row and the left column first", to match the row-by-row solver after the flip. "Tiles in place" counts grid tiles at home, not the empty space. |
| #29 Sounds and haptics | Add "Blocked by S7". The snap plays when the Parked tile lands in the corner, not when the last grid tile does. |
| #32 Share a result image | Add "Blocked by S6, S7". The image uses the shell with the slot, the full picture and an empty slot. |
| #47 Store screenshots and app icon | Add "Blocked by S6, S7". Screenshots show the slot. The app icon should show the slot, not a missing bottom-right tile. |
| #40 Acceptance pass for 1.0 | Add "Blocked by S5". The golden vectors are those of version 2. Freeze the Daily `shuffleMoves` only after S3. |
| #41, #42 Journey and Daily images | No change. The whole picture is visible during play: the top-right piece sits in the slot. |
| #21, #28, #13, #34 to #39, #43 to #46, #48 | No change. |
| Parents #1, #3, #6, #7, #8, #9, #10 | No change. |

## Creating the issues

Done 2026-12-13: #49 to #56 created with blocked-by edges among them, edges added from #29, #30, #31, #32, #40 and #47, and the bodies of #30 and #31 updated. Labels on the older issues were left as they were; the edges gate them.
