import 'dart:async';

import 'package:puzzle_core/puzzle_core.dart';
import 'package:test/test.dart';

Iterable<int> singleMoveCells(BoardState board) => [
  for (var cell = 0; cell < board.size * board.size; cell++)
    if (board.canSlide(cell)) cell,
];

/// The optimal number of Moves for every board of [size] within [maxDepth]
/// Moves of the solved board, by breadth-first search from the solved board.
Map<String, int> optimalLengths(int size, {int? maxDepth}) {
  final solved = BoardState.solved(size);
  final lengths = {solved.tiles.join(','): 0};
  var frontier = [solved];
  for (
    var depth = 1;
    frontier.isNotEmpty && (maxDepth == null || depth <= maxDepth);
    depth++
  ) {
    final next = <BoardState>[];
    for (final board in frontier) {
      for (final cell in singleMoveCells(board)) {
        final neighbor = board.copy()..slide(cell);
        final key = neighbor.tiles.join(',');
        if (lengths.containsKey(key)) continue;
        lengths[key] = depth;
        next.add(neighbor);
      }
    }
    frontier = next;
  }
  return lengths;
}

BoardState boardFromKey(int size, String key) =>
    BoardState.fromTiles(size, key.split(',').map(int.parse).toList());

/// Mirrors a board given with the empty space resting at the last cell top to
/// bottom, so it rests at the top-right cell. Optimal lengths do not change.
BoardState flipped(int size, List<int> tiles) {
  int flip(int cell) => (size - 1 - cell ~/ size) * size + cell % size;
  return BoardState.fromTiles(size, [
    for (var cell = 0; cell < size * size; cell++) flip(tiles[flip(cell)]),
  ]);
}

/// A board from Korf's 1985 list of 15-puzzle instances. His solved board has
/// the empty space first; half a turn rests it at the last cell.
BoardState korfBoard(String tiles) {
  final korf = tiles.split(' ').map(int.parse).toList();
  return flipped(4, [
    for (var cell = 0; cell < 16; cell++) 15 - korf[15 - cell],
  ]);
}

void expectSolvedIn(int moves, BoardState board, {Duration? timeLimit}) {
  final reason = '${board.tiles}';
  final solution = solveOptimal(board, timeLimit: timeLimit)!;
  expect(solution, hasLength(moves), reason: reason);
  for (final cell in solution) {
    expect(board.slide(cell), isTrue, reason: reason);
  }
  expect(board.isSolved, isTrue, reason: reason);
}

/// A board with its tiles in a seeded random order. Half of these cannot be
/// solved.
BoardState randomBoard(int size, int seed) {
  final random = Mulberry32(seed);
  final tiles = List.generate(size * size, (i) => i);
  for (var i = tiles.length - 1; i > 0; i--) {
    final j = random.nextInt(i + 1);
    final tile = tiles[i];
    tiles[i] = tiles[j];
    tiles[j] = tile;
  }
  return BoardState.fromTiles(size, tiles);
}

/// Swapping two tiles turns a board that can be solved into one that cannot,
/// and back.
BoardState withTwoTilesSwapped(BoardState board) => BoardState.fromTiles(
  board.size,
  [for (final tile in board.tiles) tile < 2 ? 1 - tile : tile],
);

void expectSampleSolvedOptimally(int size, Map<String, int> lengths) {
  final keys = lengths.keys.toList();
  for (var i = 0; i < keys.length; i += 997) {
    expectSolvedIn(lengths[keys[i]]!, boardFromKey(size, keys[i]));
  }
}

void main() {
  test('a solved board needs no Moves', () {
    expect(solveOptimal(BoardState.solved(3)), isEmpty);
  });

  test('the two hardest 3x3 boards take 31 Moves', () {
    for (final tiles in [
      [7, 5, 6, 1, 4, 3, 2, 8, 0],
      [5, 3, 6, 7, 4, 8, 2, 1, 0],
    ]) {
      expect(solveOptimal(flipped(3, tiles)), hasLength(31));
    }
  });

  test('solutions are optimal and solve the board, one Move per Slide', () {
    final lengths = optimalLengths(3);
    expect(lengths, hasLength(181440));
    expectSampleSolvedOptimally(3, lengths);
  });

  test('4x4 solutions are optimal for boards up to 16 Moves from solved', () {
    final lengths = optimalLengths(4, maxDepth: 16);
    expect(lengths.values.where((moves) => moves == 16), isNotEmpty);
    expectSampleSolvedOptimally(4, lengths);
  });

  test("4x4 boards from Korf's list take their published number of Moves", () {
    const published = {
      '14 13 15 7 11 12 9 5 6 0 2 1 4 8 10 3': 57,
      '13 5 4 10 9 12 8 14 2 3 7 1 0 15 11 6': 55,
      '4 7 14 13 10 3 9 12 11 5 6 15 1 2 8 0': 56,
      '3 14 9 11 5 4 8 2 13 12 6 7 10 1 15 0': 46,
    };
    published.forEach(
      (tiles, moves) => expectSolvedIn(moves, korfBoard(tiles)),
    );
  });

  test('an unsolvable board has no solution', () {
    for (final solvable in [
      BoardState.solved(3),
      BoardState.solved(4),
      // The empty space is not in the top row.
      korfBoard('14 13 15 7 11 12 9 5 6 0 2 1 4 8 10 3'),
    ]) {
      final board = withTwoTilesSwapped(solvable);
      expect(solveOptimal(board), isNull, reason: '${board.tiles}');
    }
  });

  test('a board that needs more than the time limit times out', () {
    // 59 Moves, seconds of search.
    final board = korfBoard('14 7 8 2 13 11 10 4 9 12 5 0 3 6 1 15');
    expect(
      () => solveOptimal(board, timeLimit: const Duration(milliseconds: 20)),
      throwsA(isA<TimeoutException>()),
    );
  });

  test('with no time at all, every unsolved board times out', () {
    for (final size in [3, 4]) {
      final board = BoardState.solved(size)..slide(size - 2);
      expect(
        () => solveOptimal(board, timeLimit: Duration.zero),
        throwsA(isA<TimeoutException>()),
        reason: 'size $size',
      );
    }
  });

  test('within the time limit the solution is still optimal', () {
    expectSolvedIn(
      46,
      korfBoard('3 14 9 11 5 4 8 2 13 12 6 7 10 1 15 0'),
      timeLimit: const Duration(minutes: 1),
    );
  });

  test('boards larger than 4x4 are rejected', () {
    expect(() => solveOptimal(BoardState.solved(5)), throwsArgumentError);
  });

  test('the row-by-row solver solves 1,000 seeded boards at 4x4 and at 5x5, '
      'one Move per Slide', () {
    for (final size in [4, 5]) {
      for (var seed = 0; seed < 1000; seed++) {
        // Exactly one of a board and its twin can be solved.
        var board = randomBoard(size, seed);
        var twin = withTwoTilesSwapped(board);
        if (solveRowByRow(board) == null) (board, twin) = (twin, board);
        final reason = '${board.tiles}';
        expect(solveRowByRow(twin), isNull, reason: reason);
        final solution = solveRowByRow(board);
        expect(solution, isNotNull, reason: reason);
        for (final cell in solution!) {
          expect(board.slide(cell), isTrue, reason: reason);
        }
        expect(board.isSolved, isTrue, reason: reason);
      }
    }
  });

  test('up to 3x3 the row-by-row solver gives a shortest solution', () {
    expect(solveRowByRow(BoardState.solved(2)..slide(3)), [1]);
    expect(
      solveRowByRow(flipped(3, [7, 5, 6, 1, 4, 3, 2, 8, 0])),
      hasLength(31),
    );
  });
}
