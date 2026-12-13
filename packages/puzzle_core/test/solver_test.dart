import 'package:puzzle_core/puzzle_core.dart';
import 'package:test/test.dart';

Iterable<int> singleMoveCells(BoardState board) => [
  for (var cell = 0; cell < board.size * board.size; cell++)
    if (board.slideLength(cell) == 1) cell,
];

/// The optimal number of Moves for every solvable 3x3 board, by breadth-first
/// search from the solved board.
Map<String, int> optimalLengths() {
  final solved = BoardState.solved(3);
  final lengths = {solved.tiles.join(): 0};
  var frontier = [solved];
  for (var depth = 1; frontier.isNotEmpty; depth++) {
    final next = <BoardState>[];
    for (final board in frontier) {
      for (final cell in singleMoveCells(board)) {
        final neighbor = board.copy()..slide(cell);
        final key = neighbor.tiles.join();
        if (lengths.containsKey(key)) continue;
        lengths[key] = depth;
        next.add(neighbor);
      }
    }
    frontier = next;
  }
  return lengths;
}

BoardState boardFromKey(String key) =>
    BoardState.fromTiles(3, key.split('').map(int.parse).toList());

void main() {
  test('a solved board needs no Moves', () {
    expect(solveOptimal(BoardState.solved(3)), isEmpty);
  });

  test('the two hardest 3x3 boards take 31 Moves', () {
    for (final tiles in [
      [7, 5, 6, 1, 4, 3, 2, 8, 0],
      [5, 3, 6, 7, 4, 8, 2, 1, 0],
    ]) {
      expect(solveOptimal(BoardState.fromTiles(3, tiles)), hasLength(31));
    }
  });

  test('solutions are optimal and solve the board, one Move per Slide', () {
    final lengths = optimalLengths();
    expect(lengths, hasLength(181440));

    final keys = lengths.keys.toList();
    for (var i = 0; i < keys.length; i += 997) {
      final board = boardFromKey(keys[i]);
      final solution = solveOptimal(board)!;
      expect(solution, hasLength(lengths[keys[i]]), reason: keys[i]);
      for (final cell in solution) {
        expect(board.slide(cell), 1, reason: keys[i]);
      }
      expect(board.isSolved, isTrue, reason: keys[i]);
    }
  });

  test('an unsolvable board has no solution', () {
    final board = BoardState.fromTiles(3, [1, 0, 2, 3, 4, 5, 6, 7, 8]);
    expect(solveOptimal(board), isNull);
  });

  test('boards larger than 3x3 are rejected', () {
    expect(() => solveOptimal(BoardState.solved(4)), throwsArgumentError);
  });
}
