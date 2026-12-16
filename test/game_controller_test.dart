import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:tile_toy/core/config.dart';
import 'package:tile_toy/features/game/game_controller.dart';

Future<List<int>?> solveNow(BoardState board) async => solveOptimal(board);

GameController controllerFor(Game game) =>
    GameController(game, solveHint: solveNow);

Game shuffled() => Game.start(size: 3, seed: 7, shuffleMoves: 40);

/// Two Moves from solved: the empty space is at the top-left.
Game almostSolved() => Game.fromJson({
  ...shuffled().toJson(),
  'tiles': [2, 0, 1, 3, 4, 5, 6, 7, 8],
});

/// A legal Slide that is not the one at [next], the hinted cell by default.
int otherSlide(GameController controller, {int? next}) =>
    List.generate(controller.board.tiles.length, (i) => i).firstWhere(
      (i) =>
          i != (next ?? controller.hintCell) &&
          controller.board.slideLength(i) > 0,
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

  test(
    'Hints and Undos are counted, and a restart starts the count over',
    () async {
      final controller = controllerFor(shuffled());
      expect((controller.hintsUsed, controller.undos), (0, 0));
      await controller.hint();
      controller.slide(controller.hintCell!);
      controller.undo();
      controller.undo();
      await controller.hint();
      expect((controller.hintsUsed, controller.undos), (2, 1));
      controller.restart();
      expect((controller.hintsUsed, controller.undos), (0, 0));
      controller.dispose();
    },
  );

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

  /// Plays [solution] on a copy of [board] and says whether it solved it.
  bool solves(BoardState board, List<int> solution) {
    final copy = board.copy();
    for (final cell in solution) {
      if (copy.slide(cell) != 1) return false;
    }
    return copy.isSolved;
  }

  test('a 4x4 Hint is optimal when the optimal solver is fast enough', () {
    final board = shuffle(size: 4, seed: 7, shuffleMoves: 20);
    Duration? limit;
    final solution = solveForHint(
      board,
      optimal: (board, {timeLimit}) {
        limit = timeLimit;
        return solveOptimal(board, timeLimit: timeLimit);
      },
    );
    expect(limit, const Duration(milliseconds: 300));
    expect(solution, solveOptimal(board));
  });

  test('a 4x4 Hint falls back to the row-by-row solver when the optimal '
      'solver is too slow', () {
    final board = shuffle(size: 4, seed: 7, shuffleMoves: 100);
    final clock = Stopwatch();
    final solution = solveForHint(
      board,
      // As slow as the limit allows, like IDA* on a hard board.
      optimal: (board, {timeLimit}) {
        clock.start();
        while (clock.elapsed < timeLimit!) {}
        throw TimeoutException('too slow', timeLimit);
      },
    );
    expect(
      clock.elapsed,
      greaterThanOrEqualTo(const Duration(milliseconds: 300)),
    );
    expect(solution, solveRowByRow(board));
    expect(solves(board, solution!), isTrue);
  });

  test('a 5x5 Hint uses the row-by-row solver', () {
    final board = shuffle(size: 5, seed: 7, shuffleMoves: 200);
    final solution = solveForHint(
      board,
      optimal: (board, {timeLimit}) => fail('5x5 is too large for it'),
    );
    expect(solves(board, solution!), isTrue);
  });

  test('a 3x3 Hint has no time limit', () {
    Duration? limit = Duration.zero;
    solveForHint(
      shuffled().board,
      optimal: (board, {timeLimit}) {
        limit = timeLimit;
        return solveOptimal(board);
      },
    );
    expect(limit, isNull);
  });

  for (final size in [4, 5]) {
    test(
      'the next Hint on ${size}x$size continues the same solution while '
      'the player follows it, and solves again after another Slide',
      () async {
        var solved = 0;
        late List<int> solution;
        final controller = GameController(
          Game.start(
            size: size,
            seed: 7,
            shuffleMoves: AppConfig.shuffleMovesBySize[size]!,
          ),
          solveHint: (board) async {
            solved++;
            return solution = solveRowByRow(board)!;
          },
        );

        final followed = <int>[];
        void follow(int slides) {
          for (var n = 0; n < slides; n++) {
            followed.add(controller.hintCell!);
            controller.slide(followed.last);
          }
        }

        await controller.hint();
        follow(5);
        expect(controller.hintCell, isNull);
        // A Slide along the solution without a Hint keeps it too.
        followed.add(solution[5]);
        controller.slide(solution[5]);

        expect(await controller.hint(), isTrue);
        follow(5);
        expect(solved, 1);
        expect(followed, solution.take(11));

        controller.slide(otherSlide(controller, next: solution[11]));
        expect(await controller.hint(), isTrue);
        expect(solved, 2);
        expect(controller.hintCell, solution.first);
        controller.dispose();
      },
    );
  }

  group('stuck', () {
    const window = Duration(milliseconds: 150);
    const step = Duration(milliseconds: 100);

    GameController stuckController([Game? game]) => GameController(
      game ?? almostSolved(),
      solveHint: solveNow,
      stuckAfter: window,
    );

    /// From almostSolved, a Slide that takes a tile off its home cell.
    const backward = 3;

    test('a Game with no progress for the whole window is stuck', () async {
      final controller = stuckController();
      controller.slide(backward);
      expect(controller.stuck, isFalse);
      await Future<void>.delayed(window + step);
      expect(controller.stuck, isTrue);
      controller.dispose();
    });

    test('the clock decides: an untouched Game is never stuck', () async {
      final controller = stuckController();
      await Future<void>.delayed(window + step);
      expect(controller.stuck, isFalse);
      controller.dispose();
    });

    test('a Game is stuck at most once, and the next Slide ends it', () async {
      final controller = stuckController();
      controller.slide(backward);
      await Future<void>.delayed(window + step);
      expect(controller.stuck, isTrue);
      controller.slide(otherSlide(controller));
      expect(controller.stuck, isFalse);
      await Future<void>.delayed(window + step);
      expect(controller.stuck, isFalse);

      controller.restart();
      controller.slide(otherSlide(controller));
      await Future<void>.delayed(window + step);
      expect(controller.stuck, isTrue);
      controller.dispose();
    });

    test('more tiles at home restart the window; the empty space and the '
        'Parked tile do not count', () async {
      final controller = stuckController();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      controller.slide(backward);
      await Future<void>.delayed(step);
      // Back home: 6 tiles again, not more than the best of 6.
      controller.slide(0);
      expect(controller.stuck, isFalse);
      await Future<void>.delayed(step);
      expect(controller.stuck, isTrue);
      controller.dispose();
    });

    test('a tile brought home restarts the window', () async {
      final controller = stuckController();
      controller.slide(1);
      await Future<void>.delayed(step);
      controller.slide(2);
      expect(controller.isSolved, isTrue);
      expect(controller.stuck, isFalse);
      controller.dispose();
    });

    test('Undo does not lower the best, and it ends a stuck Game', () async {
      final controller = stuckController();
      controller.slide(1);
      controller.slide(4);
      await Future<void>.delayed(step);
      controller.undo();
      expect(controller.stuck, isFalse);
      await Future<void>.delayed(step);
      expect(controller.stuck, isTrue);
      // Undoing the Slide that brought a tile home leaves fewer tiles at
      // home than the best, which still stands.
      controller.undo();
      expect(controller.stuck, isFalse);
      controller.dispose();
    });
  });

  group('First Game', () {
    test('the First Game needs exactly 6 Moves', () {
      final game = startFirstGame();
      expect(game.size, 3);
      expect(game.shuffleMoves, 6);
      expect(solveOptimal(game.board)!.length, 6);
    });

    test('the Pointer walks an optimal solution to the win', () {
      final controller = GameController(startFirstGame(), firstGame: true);
      for (var left = 6; left > 0; left--) {
        final cell = controller.pointerCell!;
        expect(controller.board.slideLength(cell), 1);
        final next = controller.board.copy()..slide(cell);
        expect(solveOptimal(next)!.length, left - 1);
        controller.slide(cell);
      }
      expect(controller.isSolved, isTrue);
      expect(controller.pointerCell, isNull);
      controller.dispose();
    });

    test('the Pointer follows the player off the path, on Undo and on '
        'restart', () {
      final controller = GameController(startFirstGame(), firstGame: true);
      final first = controller.pointerCell!;
      controller.slide(otherSlide(controller, next: first));
      expect(controller.pointerCell, solveOptimal(controller.board)!.first);
      controller.undo();
      expect(controller.pointerCell, first);
      controller.slide(first);
      controller.restart();
      expect(controller.pointerCell, first);
      controller.dispose();
    });

    test('a Game that is not the First Game has no Pointer', () {
      final controller = controllerFor(startFirstGame());
      expect(controller.pointerCell, isNull);
      controller.dispose();
    });
  });
}
