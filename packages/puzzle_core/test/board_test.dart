import 'package:puzzle_core/puzzle_core.dart';
import 'package:test/test.dart';

void main() {
  test('a solved board is solved and has distance 0', () {
    final board = BoardState.solved(4);
    expect(board.isSolved, isTrue);
    expect(board.blankIndex, 15);
    expect(board.manhattanDistance, 0);
  });

  test('a Slide shifts the whole line and counts one Move per tile', () {
    final board = BoardState.solved(3);
    // Cell 6 is the left end of the bottom row; the empty space is at 8.
    expect(board.slide(6), 2);
    expect(board.tiles, [0, 1, 2, 3, 4, 5, 8, 6, 7]);
    expect(board.blankIndex, 6);
    // Cell 0 is the top of the left column.
    expect(board.slide(0), 2);
    expect(board.tiles, [8, 1, 2, 0, 4, 5, 3, 6, 7]);
    expect(board.manhattanDistance, 4);
  });

  test('a Slide off the line of the empty space does nothing', () {
    final board = BoardState.solved(3);
    expect(board.slide(4), 0);
    expect(board.slide(8), 0);
    expect(board.slide(-1), 0);
    expect(board.slide(9), 0);
    expect(board.isSolved, isTrue);
  });

  test('fromTiles rejects anything that is not a full permutation', () {
    expect(BoardState.fromTiles(2, [3, 0, 1, 2]).blankIndex, 0);
    expect(() => BoardState.fromTiles(2, [0, 1, 2]), throwsFormatException);
    expect(() => BoardState.fromTiles(2, [0, 1, 1, 3]), throwsFormatException);
    expect(() => BoardState.fromTiles(2, [0, 1, 2, 4]), throwsFormatException);
  });
}
