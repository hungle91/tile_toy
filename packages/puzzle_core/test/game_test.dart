import 'dart:convert';

import 'package:puzzle_core/puzzle_core.dart';
import 'package:test/test.dart';

void main() {
  Game newGame() => Game.start(size: 3, seed: 1, shuffleMoves: 15);

  /// The cells next to the empty space.
  List<int> movable(Game game) => [
    for (var i = 0; i < 9; i++)
      if (game.board.canSlide(i)) i,
  ];

  test('a Slide is one Move; an illegal one adds none', () {
    final game = newGame();
    expect(game.slide(game.board.blankIndex), isFalse);
    expect(game.moves, 0);
    expect(game.canUndo, isFalse);
    expect(game.slide(movable(game).first), isTrue);
    expect(game.moves, 1);
  });

  test('undo restores the board and still counts the Moves', () {
    final game = newGame();
    final before = game.board.tiles;
    game.slide(movable(game).first);
    expect(game.undo(), isTrue);
    expect(game.board.tiles, before);
    expect(game.moves, 2);
    expect(game.undo(), isFalse);
  });

  test('a Game survives a JSON round trip, undo history included', () {
    final game = newGame()..elapsed = const Duration(seconds: 12);
    final before = game.board.tiles;
    game.slide(movable(game).first);
    game.slide(movable(game).last);

    final restored = Game.fromJson(
      jsonDecode(jsonEncode(game.toJson())) as Map<String, dynamic>,
    );
    expect(restored.board.tiles, game.board.tiles);
    expect(restored.moves, 2);
    expect(restored.elapsed, const Duration(seconds: 12));
    expect(restored.seed, 1);
    restored
      ..undo()
      ..undo();
    expect(restored.board.tiles, before);
  });

  test('fromJson rejects a history whose Slides do not undo one by one', () {
    // Saved before docs/adr/0003: the top row slid as a whole line, from
    // the empty space at 2 to cell 0.
    final json = {
      ...newGame().toJson(),
      'tiles': [2, 0, 1, 3, 4, 5, 6, 7, 8],
      'history': [2],
    };
    expect(() => Game.fromJson(json), throwsFormatException);
    expect(
      Game.fromJson({
        ...json,
        'tiles': [0, 2, 1, 3, 4, 5, 6, 7, 8],
      }).canUndo,
      isTrue,
    );
  });

  test('fromJson rejects malformed data', () {
    final json = newGame().toJson();
    expect(
      () => Game.fromJson({
        ...json,
        'tiles': [0, 1],
      }),
      throwsFormatException,
    );
    expect(() => Game.fromJson({...json, 'moves': 'x'}), throwsFormatException);
    expect(
      () => Game.fromJson({
        ...json,
        'history': [99],
      }),
      throwsFormatException,
    );
    expect(
      () => Game.fromJson({...json, 'shuffleVersion': 1}),
      throwsFormatException,
    );
  });

  test('the Game is solved once every tile is home', () {
    final game = Game.fromJson({
      ...newGame().toJson(),
      'tiles': [0, 2, 1, 3, 4, 5, 6, 7, 8],
    });
    expect(game.isSolved, isFalse);
    game.slide(2);
    expect(game.isSolved, isTrue);
  });
}
