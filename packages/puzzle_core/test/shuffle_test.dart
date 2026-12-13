import 'dart:math' show min;

import 'package:puzzle_core/puzzle_core.dart';
import 'package:test/test.dart';

/// A board is reachable from the solved one exactly when the parity of its
/// permutation equals the parity of the empty space's distance from home, the
/// top-right cell.
bool isSolvable(BoardState board) {
  final tiles = board.tiles.toList();
  var swaps = 0;
  for (var i = 0; i < tiles.length; i++) {
    while (tiles[i] != i) {
      final target = tiles[i];
      tiles[i] = tiles[target];
      tiles[target] = target;
      swaps++;
    }
  }
  final size = board.size;
  final blankDistance =
      board.blankIndex ~/ size + (size - 1 - board.blankIndex % size);
  return swaps.isEven == blankDistance.isEven;
}

void main() {
  // Golden vectors for shuffleVersion 2. If one fails, the Shuffle changed:
  // see docs/adr/0001 and 0002 before touching the expected values.
  test('golden vectors for shuffleVersion 2', () {
    expect(shuffleVersion, 2);
    List<int> tiles(int size, int seed, int moves) =>
        shuffle(size: size, seed: seed, shuffleMoves: moves).tiles;

    expect(tiles(3, 5, 6), [0, 1, 5, 6, 2, 4, 7, 3, 8]);
    expect(tiles(3, 1, 15), [4, 0, 3, 2, 6, 1, 7, 8, 5]);
    expect(tiles(3, 42, 60), [1, 6, 5, 4, 8, 7, 2, 3, 0]);
    expect(tiles(4, 2026, 80), [
      5, 14, 15, 6, 8, 10, 3, 2, 4, 0, 13, 11, 1, 9, 12, 7, //
    ]);
    expect(tiles(4, 7, 200), [
      2, 12, 15, 9, 3, 5, 7, 1, 8, 11, 10, 0, 13, 6, 14, 4, //
    ]);
    expect(tiles(5, 99, 400), [
      18, 9, 19, 12, 23, 3, 8, 21, 5, 15, 10, 16, 6, 13, 4, 0, 7, 11, //
      22, 2, 20, 17, 1, 14, 24,
    ]);
  });

  for (final (size, moves) in [(3, 60), (4, 200), (5, 400)]) {
    test('10,000 seeds at ${size}x$size are solvable and far from solved', () {
      for (var seed = 0; seed < 10000; seed++) {
        final board = shuffle(size: size, seed: seed, shuffleMoves: moves);
        expect(board.isSolved, isFalse, reason: 'seed $seed');
        expect(isSolvable(board), isTrue, reason: 'seed $seed');
        expect(
          board.manhattanDistance,
          greaterThanOrEqualTo(min(moves ~/ 4, size * size)),
          reason: 'seed $seed',
        );
      }
    });
  }

  test('a short Shuffle never returns the solved board', () {
    for (var seed = 0; seed < 2000; seed++) {
      expect(shuffle(size: 3, seed: seed, shuffleMoves: 1).isSolved, isFalse);
    }
  });

  test('rejects a Shuffle of zero Moves', () {
    expect(
      () => shuffle(size: 3, seed: 1, shuffleMoves: 0),
      throwsArgumentError,
    );
  });

  test('a seed the Shuffle does not keep gives the board of the next seed', () {
    // 20 Moves, as no 3x3 seed below 2000 is dropped at 15 in version 2.
    List<int> tiles(int seed) =>
        shuffle(size: 3, seed: seed, shuffleMoves: 20).tiles;
    bool keeps(int seed) =>
        shuffleKeepsSeed(size: 3, seed: seed, shuffleMoves: 20);

    final dropped = [
      for (var seed = 0; seed < 2000; seed++)
        if (!keeps(seed)) seed,
    ];
    expect(dropped, isNotEmpty);
    expect(dropped.length, lessThan(2000));
    for (final seed in dropped) {
      expect(tiles(seed), tiles(seed + 1), reason: 'seed $seed');
    }
  });
}
