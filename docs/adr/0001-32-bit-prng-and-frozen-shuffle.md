# 32-bit PRNG and a frozen, versioned Shuffle

> Amended by [ADR 0002](0002-parking-slot-and-shuffle-version-2.md): Shuffle version 1 was retired before any release.

A seed must produce the same Puzzle on every device and every app version, and later on a server that replays Daily Puzzle results, which may not run Dart. We therefore generate Puzzles with Mulberry32 and hash seed strings with FNV-1a 32-bit, both of which use only 32-bit operations, and we treat the Shuffle algorithm as frozen: it carries a `shuffleVersion`, and golden vectors (seed to starting board) are checked in tests.

## Considered Options

- **PCG32**: rejected because its 64-bit multiply needs BigInt in JavaScript, so a TypeScript port or a dart2js build could silently disagree with the app.
- **`dart:math` `Random`**: rejected because its sequence is not guaranteed to stay the same across SDK versions.

## Consequences

- Any change to the PRNG, the seed hash, how a Move is picked or the reseed rule changes every Daily Puzzle and every shipped Level. Such a change needs a new `shuffleVersion`, and, from the first release on, old versions must keep working.
- A seed is 32 bits.
- The minimum Manhattan distance from the solved board is derived as `min(shuffleMoves ÷ 4, N²)`. It is part of the frozen algorithm and is not stored in a Level.
- The Daily Puzzle's board size and Shuffle length per weekday are constants in `puzzle_core` under the same `shuffleVersion`. The day's image is not part of this contract.
