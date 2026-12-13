import 'package:puzzle_core/puzzle_core.dart';
import 'package:test/test.dart';

void main() {
  test('a solved board is solved and has distance 0', () {
    final board = BoardState.solved(4);
    expect(board.isSolved, isTrue);
    expect(board.blankIndex, 3);
    expect(board.blank, 3);
    expect(board.manhattanDistance, 0);
  });

  test('a Slide shifts the whole line and counts one Move per tile', () {
    final board = BoardState.solved(3);
    // Cell 0 is the left end of the top row; the empty space is at 2.
    expect(board.slide(0), 2);
    expect(board.tiles, [2, 0, 1, 3, 4, 5, 6, 7, 8]);
    expect(board.blankIndex, 0);
    // Cell 6 is the bottom of the left column.
    expect(board.slide(6), 2);
    expect(board.tiles, [3, 0, 1, 6, 4, 5, 2, 7, 8]);
    expect(board.manhattanDistance, 4);
  });

  test('a Slide off the line of the empty space does nothing', () {
    final board = BoardState.solved(3);
    expect(board.slide(4), 0);
    expect(board.slide(6), 0);
    expect(board.slide(-1), 0);
    expect(board.slide(9), 0);
    expect(board.isSolved, isTrue);
  });

  test('fromTiles rejects anything that is not a full permutation', () {
    expect(BoardState.fromTiles(2, [1, 0, 3, 2]).blankIndex, 0);
    expect(() => BoardState.fromTiles(2, [0, 1, 2]), throwsFormatException);
    expect(() => BoardState.fromTiles(2, [0, 1, 1, 3]), throwsFormatException);
    expect(() => BoardState.fromTiles(2, [0, 1, 2, 4]), throwsFormatException);
  });
}
