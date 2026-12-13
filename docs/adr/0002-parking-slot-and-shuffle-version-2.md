# Parking slot, an empty space at the top-right, and Shuffle version 2

The real toy has a full N×N picture and a parking slot above the top-right cell. The top-right piece waits there while the player solves the rest. Whenever the slot is empty the grid is full, so the only legal action is pushing that piece back up. The piece in the slot is therefore always the picture's top-right piece, and a Puzzle plays like the classic sliding puzzle with one difference: the empty space rests at the top-right cell (index `size - 1`), not the bottom-right one.

We model it that way. `BoardState` stays an N×N board with `blank == size - 1`, and tile `i` still belongs at cell `i`. The Parking slot is display, not board state. A Puzzle starts with the Parked tile in the slot, and when every other tile is home it slides into the corner on its own. That slide is not a Move. (Amended on 2026-12-14, see below: the player can also slide the Parked tile down and back up.)

This changes where the Shuffle starts, so it changes every Puzzle. The Shuffle becomes `shuffleVersion` 2. Version 1 is removed, not kept, although [ADR 0001](0001-32-bit-prng-and-frozen-shuffle.md) says old versions must keep working. We accept that once because no Puzzle has reached a player: there is no store release, no tag, and internal testing is still open. From the first release on, ADR 0001's rule applies as written. The golden vectors of version 1 are replaced by those of version 2. A saved Game with another `shuffleVersion` must be dropped on its own without losing the rest of the save, which today's `SaveService` does not do; the parking slot issues deliver that before the version changes.

## Considered Options

- **A board of N²+1 cells with the slot as a cell**: rejected because it adds rules (a cell only one tile can reach, a legal Move that is never useful) and gives the same play.
- **Keep version 1 next to version 2**: rejected because nothing shipped, so version 1 would be dead code with golden vectors nobody can reach.
- **Flip the board top to bottom around the solvers and keep their code**: rejected during #53. `BoardState` marks the empty space by the value `size - 1`, so a flipped board would mark the wrong tile as empty; the solvers would need their own board type. Their assumptions turned out to sit in three places, which we changed instead.

## Consequences

- The solvers aim at the top-right empty space directly: `_isSolvable` measures the empty space's distance from the top-right cell, IDA*'s linear conflict skips `board.blank`, and the row-by-row solver leaves the 3x3 corner around the top-right cell for the optimal solver.
- The row-by-row solver therefore fills the bottom row and the left column first. The anti-frustration tip follows it.
- Tests that pin boards written for the empty space at the last cell mirror them top to bottom with `f(cell) = (size - 1 - cell ~/ size) * size + cell % size`, as `[for c in cells: f(tiles[f(c)])]`. The mirror keeps optimal lengths.
- The parity of a solvable board is measured from the top-right corner.
- Every Journey Level's seed and Par change, and every Daily Puzzle changes. The Level files are regenerated.
- Two Blanks (1.2) needs a redesign before 1.1 design work starts, because two empty spaces do not map onto one Parking slot.

## Amendment, 2026-12-14: the Parked tile moves like the real toy's

The owner asked for the Parked tile to move as it does on the real toy. When the empty space is at the top-right cell, a tap or drag on the Parked tile slides it down into that cell, and another slides it back up. While it is down the grid is full, so no other tile moves.

This stays display only, as above: `BoardState` does not change, neither slide is a Move, and nothing is saved. The Shuffle, Par, Undo and Hints are untouched. An Undo while the Parked tile is down sends it back up. A solved board at rest, as on Home when no Game is unfinished, shows the Parked tile home with the gaps open.
