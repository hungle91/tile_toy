import 'dart:math' show min;

import 'package:puzzle_core/puzzle_core.dart';
import 'package:test/test.dart';

/// A board is reachable from the solved one exactly when the parity of its
/// permutation equals the parity of the empty space's distance from home.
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
      (size - 1 - board.blankIndex ~/ size) +
      (size - 1 - board.blankIndex % size);
  return swaps.isEven == blankDistance.isEven;
}

void main() {
  // Golden vectors for shuffleVersion 1. If one fails, the Shuffle changed:
  // see docs/adr/0001 before touching the expected values.
  test('golden vectors for shuffleVersion 1', () {
    expect(shuffleVersion, 1);
    List<int> tiles(int size, int seed, int moves) =>
        shuffle(size: size, seed: seed, shuffleMoves: moves).tiles;

    expect(tiles(3, 5, 6), [0, 1, 2, 6, 8, 4, 7, 3, 5]);
    expect(tiles(3, 1, 15), [4, 1, 0, 8, 3, 2, 6, 7, 5]);
    expect(tiles(3, 42, 60), [0, 7, 1, 4, 2, 5, 8, 6, 3]);
    expect(tiles(4, 2026, 80), [
      5,
      0,
      4,
      1,
      12,
      9,
      10,
      2,
      14,
      11,
      15,
      7,
      13,
      3,
      6,
      8,
    ]);
    expect(tiles(4, 7, 200), [
      7,
      14,
      5,
      8,
      10,
      15,
      4,
      6,
      1,
      0,
      12,
      13,
      9,
      11,
      3,
      2,
    ]);
    expect(tiles(5, 99, 400), [
      22, 12, 16, 11, 14, 3, 4, 19, 10, 20, 2, 15, 0, //
      8, 24, 7, 6, 18, 23, 1, 21, 13, 5, 17, 9,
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
    List<int> tiles(int seed) =>
        shuffle(size: 3, seed: seed, shuffleMoves: 15).tiles;
    bool keeps(int seed) =>
        shuffleKeepsSeed(size: 3, seed: seed, shuffleMoves: 15);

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
