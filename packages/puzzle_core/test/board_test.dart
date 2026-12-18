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

  test('a Slide moves one tile next to the empty space into it', () {
    final board = BoardState.solved(3);
    // The empty space is at 2, the right end of the top row.
    expect(board.slide(1), isTrue);
    expect(board.tiles, [0, 2, 1, 3, 4, 5, 6, 7, 8]);
    expect(board.blankIndex, 1);
    expect(board.slide(4), isTrue);
    expect(board.tiles, [0, 4, 1, 3, 2, 5, 6, 7, 8]);
    expect(board.manhattanDistance, 2);
  });

  test('a tile not next to the empty space cannot slide, even in its line', () {
    final board = BoardState.solved(3);
    for (final cell in [0, 2, 3, 4, 6, 8, -1, 9]) {
      expect(board.canSlide(cell), isFalse, reason: 'cell $cell');
      expect(board.slide(cell), isFalse, reason: 'cell $cell');
    }
    expect(board.isSolved, isTrue);
  });

  test('the right end of a row is not next to the left end of the next', () {
    // The empty space is at 3, the left end of the middle row.
    final board = BoardState.fromTiles(3, [0, 1, 3, 2, 4, 5, 6, 7, 8]);
    expect(
      [
        for (var c = 0; c < 9; c++)
          if (board.canSlide(c)) c,
      ],
      [0, 4, 6],
    );
  });

  test('fromTiles rejects anything that is not a full permutation', () {
    expect(BoardState.fromTiles(2, [1, 0, 3, 2]).blankIndex, 0);
    expect(() => BoardState.fromTiles(2, [0, 1, 2]), throwsFormatException);
    expect(() => BoardState.fromTiles(2, [0, 1, 1, 3]), throwsFormatException);
    expect(() => BoardState.fromTiles(2, [0, 1, 2, 4]), throwsFormatException);
  });
}
