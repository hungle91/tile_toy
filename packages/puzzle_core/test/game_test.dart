import 'dart:convert';

import 'package:puzzle_core/puzzle_core.dart';
import 'package:test/test.dart';

void main() {
  Game newGame() => Game.start(size: 3, seed: 1, shuffleMoves: 15);

  /// A cell two tiles away from the empty space, in its row or column.
  int twoTileSlide(Game game) => List.generate(
    9,
    (i) => i,
  ).firstWhere((i) => game.board.slideLength(i) == 2);

  test('a Slide adds one Move per tile; an illegal one adds none', () {
    final game = newGame();
    expect(game.slide(game.board.blankIndex), 0);
    expect(game.moves, 0);
    expect(game.canUndo, isFalse);
    expect(game.slide(twoTileSlide(game)), 2);
    expect(game.moves, 2);
  });

  test('undo restores the board and still counts the Moves', () {
    final game = newGame();
    final before = game.board.tiles;
    game.slide(twoTileSlide(game));
    expect(game.undo(), 2);
    expect(game.board.tiles, before);
    expect(game.moves, 4);
    expect(game.undo(), 0);
  });

  test('a Game survives a JSON round trip, undo history included', () {
    final game = newGame()..elapsed = const Duration(seconds: 12);
    final before = game.board.tiles;
    game.slide(twoTileSlide(game));

    final restored = Game.fromJson(
      jsonDecode(jsonEncode(game.toJson())) as Map<String, dynamic>,
    );
    expect(restored.board.tiles, game.board.tiles);
    expect(restored.moves, 2);
    expect(restored.elapsed, const Duration(seconds: 12));
    expect(restored.seed, 1);
    restored.undo();
    expect(restored.board.tiles, before);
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
      () => Game.fromJson({...json, 'shuffleVersion': 2}),
      throwsFormatException,
    );
  });

  test('the Game is solved once every tile is home', () {
    final game = Game.fromJson({
      ...newGame().toJson(),
      'tiles': [0, 1, 2, 3, 4, 5, 6, 8, 7],
    });
    expect(game.isSolved, isFalse);
    game.slide(8);
    expect(game.isSolved, isTrue);
  });
}
