import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:tile_toy/features/game/game_controller.dart';

Future<List<int>?> solveNow(BoardState board) async => solveOptimal(board);

GameController controllerFor(Game game) =>
    GameController(game, solveHint: solveNow);

Game shuffled() => Game.start(size: 3, seed: 7, shuffleMoves: 40);

/// Two Moves from solved: the empty space is at the bottom-left.
Game almostSolved() => Game.fromJson({
  ...shuffled().toJson(),
  'tiles': [0, 1, 2, 3, 4, 5, 8, 6, 7],
});

int otherSlide(GameController controller) =>
    List.generate(9, (i) => i).firstWhere(
      (i) => i != controller.hintCell && controller.board.slideLength(i) > 0,
    );

void main() {
  test('a Hint guides 5 Slides of an optimal solution, each a normal '
      'Move', () async {
    final controller = controllerFor(shuffled());
    final optimal = solveOptimal(controller.board)!.length;
    expect(optimal, greaterThan(5));
    expect(controller.hintCell, isNull);

    expect(await controller.hint(), isTrue);
    expect(controller.canHint, isFalse);
    for (var n = 0; n < 5; n++) {
      expect(controller.slide(controller.hintCell!), 1);
    }
    expect(controller.hintCell, isNull);
    expect(controller.canHint, isTrue);
    expect(controller.moves, 5);
    expect(solveOptimal(controller.board)!.length, optimal - 5);
    controller.dispose();
  });

  test('a Hint ends when the player makes any other Slide', () async {
    final controller = controllerFor(shuffled());
    await controller.hint();
    controller.slide(controller.hintCell!);
    expect(controller.hintCell, isNotNull);
    controller.slide(otherSlide(controller));
    expect(controller.hintCell, isNull);
    controller.dispose();
  });

  test('a Hint ends on Undo and on restart', () async {
    final controller = controllerFor(shuffled());
    await controller.hint();
    controller.slide(controller.hintCell!);
    controller.undo();
    expect(controller.hintCell, isNull);

    await controller.hint();
    expect(controller.hintCell, isNotNull);
    controller.restart();
    expect(controller.hintCell, isNull);
    controller.dispose();
  });

  test('a Hint ends when the Puzzle is solved', () async {
    final controller = controllerFor(almostSolved());
    expect(await controller.hint(), isTrue);
    controller.slide(controller.hintCell!);
    controller.slide(controller.hintCell!);
    expect(controller.isSolved, isTrue);
    expect(controller.hintCell, isNull);
    expect(controller.canHint, isFalse);
    controller.dispose();
  });

  test('a tile that cannot move does not end the Hint', () async {
    final controller = controllerFor(shuffled());
    await controller.hint();
    final hinted = controller.hintCell;
    final stuck = List.generate(9, (i) => i).firstWhere(
      (i) =>
          i != controller.board.blankIndex &&
          controller.board.slideLength(i) == 0,
    );
    expect(controller.slide(stuck), 0);
    expect(controller.hintCell, hinted);
    controller.dispose();
  });

  test('a Slide made while the solver runs cancels the Hint', () async {
    final solving = Completer<List<int>?>();
    final controller = GameController(
      shuffled(),
      solveHint: (board) => solving.future,
    );
    final started = controller.hint();
    expect(controller.canHint, isFalse);
    final stale = solveOptimal(controller.board);
    controller.slide(otherSlide(controller));
    solving.complete(stale);
    expect(await started, isFalse);
    expect(controller.hintCell, isNull);
    expect(controller.canHint, isTrue);
    controller.dispose();
  });

  test('the app solver finds the optimal solution in an isolate', () async {
    final board = shuffled().board;
    expect(await solveHintInIsolate(board), solveOptimal(board));
  });

  test('only 3x3 Games have Hints', () async {
    final controller = controllerFor(
      Game.start(size: 4, seed: 7, shuffleMoves: 100),
    );
    expect(controller.canHint, isFalse);
    expect(await controller.hint(), isFalse);
    controller.dispose();
  });
}
