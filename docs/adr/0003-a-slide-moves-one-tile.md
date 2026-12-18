# A Slide moves one tile

Until 2026-12-18 a Slide shifted a whole line, like the real toy: a tap on a tile in the empty space's row or column moved that tile and every tile between it and the empty space, one Move per tile. After playing it, the owner judged that a bug. A tile must not move while the tiles between it and the empty space have not moved.

A Slide now moves only a tile next to the empty space, into the empty space. Every Slide is one Move. A tap on a tile further along the line bumps it, as a tap on a tile out of line always did. `BoardState.canSlide` replaces `slideLength`, and `slide` returns whether the tile moved.

## Consequences

- The Shuffle and the solvers always moved one tile at a time, so every Puzzle, every golden vector, every Par and every Hint stay as they are. `shuffleVersion` stays 2; ADR 0001's rule is not touched.
- A Move keeps its meaning, so move counts, Par and stars compare as before.
- `Game.fromJson` now checks that every Slide in the saved history undoes one tile at a time. A Game saved before this change with a Slide of a whole line in its history fails that check, and `SaveService` drops it on its own. No Game has reached a player: the app is still in internal testing.
- The website's try-it board follows the same rule through `core.js`, and drags only the touched tile.
- Two Blanks (1.2) follows the same rule when it is redesigned.
