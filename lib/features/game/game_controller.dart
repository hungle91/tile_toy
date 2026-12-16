import 'dart:async';
import 'dart:math' show Random;

import 'package:flutter/foundation.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../../core/config.dart';

/// A new Game on a Puzzle of [size], with a random seed when none is given.
Game startGame(int size, {int? seed}) => Game.start(
  size: size,
  seed: seed ?? Random().nextInt(1 << 32),
  shuffleMoves: AppConfig.shuffleMovesBySize[size]!,
);

/// the First Game, the same for every player.
Game startFirstGame() => Game.start(
  size: 3,
  seed: AppConfig.firstGameSeed,
  shuffleMoves: AppConfig.firstGameShuffleMoves,
);

/// Finds a solution of a board for a Hint: the cell to Slide at each Move.
typedef HintSolver = Future<List<int>?> Function(BoardState board);

/// The solution a Hint follows. 3x3 gets a shortest one. 4x4 gets a shortest
/// one when [optimal] finds it within [AppConfig.hintTimeLimit], else the
/// row-by-row one. Larger boards always get the row-by-row one.
List<int>? solveForHint(
  BoardState board, {
  List<int>? Function(BoardState board, {Duration? timeLimit}) optimal =
      solveOptimal,
}) {
  if (board.size > 4) return solveRowByRow(board);
  try {
    return optimal(
      board,
      timeLimit: board.size == 4 ? AppConfig.hintTimeLimit : null,
    );
  } on TimeoutException {
    return solveRowByRow(board);
  }
}

/// [solveForHint] in an isolate, so the interface never waits.
Future<List<int>?> solveHintInIsolate(BoardState board) =>
    compute(solveForHint, board);

/// Runs one Game and its clock, and tells listeners when either changes.
class GameController extends ChangeNotifier {
  /// Runs [game], new or restored. [onChanged] hears every change worth
  /// saving: each Slide, Undo and restart, and the clock stopping.
  /// The [firstGame] shows a Pointer at the next Slide of a shortest solution.
  GameController(
    Game game, {
    this.onChanged,
    this.solveHint = solveHintInIsolate,
    this.firstGame = false,
    this.stuckAfter = AppConfig.stuckAfter,
  }) : _game = game,
       _elapsedBefore = game.elapsed {
    _point();
    _resetStuck();
  }

  final bool firstGame;

  /// How long the Game may go without more tiles at home before it is stuck.
  final Duration stuckAfter;

  final void Function(Game game)? onChanged;
  final HintSolver solveHint;

  Game _game;

  /// Play time from before this controller ran the Game.
  Duration _elapsedBefore;
  final Stopwatch _clock = Stopwatch();
  Timer? _tick;
  bool _started = false;

  /// The rest of the solution the last Hint followed, next cell first. Kept
  /// for as long as every Slide follows it, so the next Hint continues it.
  List<int> _solution = const [];

  /// Slides the running Hint still guides.
  int _hintSlidesLeft = 0;
  bool _solving = false;
  bool _disposed = false;
  int? _pointerCell;

  int _bestHome = 0;

  /// The play time at which [_bestHome] was last exceeded.
  Duration _bestAt = Duration.zero;
  bool _stuckDone = false;

  /// Hints started and Undos made since this run of the Game began. A
  /// restored Game counts from 0, and so does a restart.
  int hintsUsed = 0;
  int undos = 0;

  Game get game => _game;
  BoardState get board => _game.board;
  int get moves => _game.moves;
  bool get isSolved => _game.isSolved;
  bool get canUndo => _game.canUndo && !isSolved;
  Duration get elapsed => _elapsedBefore + _clock.elapsed;

  /// The cell of the tile the running Hint asks the player to Slide.
  int? get hintCell => _hintSlidesLeft > 0 ? _solution.first : null;

  /// The cell the Pointer shows in the First Game: the next Slide.
  int? get pointerCell => _pointerCell;

  /// Whether the Game is stuck: [stuckAfter] of play time without the tiles
  /// at home exceeding their best. It happens once a Game and ends with the
  /// next Slide or Undo.
  bool get stuck => !_stuckDone && !isSolved && elapsed - _bestAt >= stuckAfter;

  /// Whether a Hint can start now.
  bool get canHint => !isSolved && _hintSlidesLeft == 0 && !_solving;

  /// Starts a Hint: a guided run of up to [AppConfig.hintSlides] Slides.
  /// It ends early when the player makes any other Slide. Returns whether
  /// it started.
  Future<bool> hint() async {
    if (!canHint) return false;
    if (_solution.isEmpty) {
      final clock = Stopwatch()..start();
      _solving = true;
      notifyListeners();
      final tiles = board.tiles;
      List<int>? solution;
      try {
        solution = await solveHint(board.copy());
      } finally {
        _solving = false;
      }
      if (_disposed) return false;
      // The player may have slid a tile while the solver ran.
      if (solution != null && listEquals(tiles, board.tiles)) {
        _solution = solution;
        if (kDebugMode && _game.size > 3) {
          final size = _game.size;
          debugPrint(
            'Hint ${size}x$size: first blink after '
            '${clock.elapsedMilliseconds} ms',
          );
        }
      }
    }
    _hintSlidesLeft = _solution.length.clamp(0, AppConfig.hintSlides);
    notifyListeners();
    if (_hintSlidesLeft > 0) hintsUsed++;
    return _hintSlidesLeft > 0;
  }

  /// Slides the line at [index]. Returns the number of Moves made.
  /// The clock starts on the first touch, legal or not.
  int slide(int index) {
    if (isSolved) return 0;
    _started = true;
    resume();
    final followed = index == _solution.firstOrNull;
    final wasStuck = stuck;
    final made = _game.slide(index);
    if (made > 0) {
      if (wasStuck) _stuckDone = true;
      if (followed) {
        _solution = _solution.sublist(1);
        if (_hintSlidesLeft > 0) _hintSlidesLeft--;
      } else {
        _endHint();
      }
      _changed();
    }
    return made;
  }

  void undo() {
    if (!canUndo) return;
    if (stuck) _stuckDone = true;
    _game.undo();
    undos++;
    _endHint();
    _changed();
  }

  /// Starts the same Puzzle again from its starting board.
  void restart() {
    _game = Game.start(
      size: _game.size,
      seed: _game.seed,
      shuffleMoves: _game.shuffleMoves,
    );
    _started = false;
    hintsUsed = 0;
    undos = 0;
    _endHint();
    _elapsedBefore = Duration.zero;
    _stopClock();
    _clock.reset();
    _resetStuck();
    _changed();
  }

  /// Stops the clock: the pause menu is open or the app left the foreground.
  void pause() {
    if (_clock.isRunning) {
      _stopClock();
      _changed();
    } else {
      notifyListeners();
    }
  }

  /// Runs the clock again, if the Game has been touched and is not solved.
  void resume() {
    if (!_started || isSolved || _clock.isRunning) return;
    _clock.start();
    _tick = Timer.periodic(
      const Duration(seconds: 1),
      (_) => notifyListeners(),
    );
  }

  void _endHint() {
    _solution = const [];
    _hintSlidesLeft = 0;
  }

  // Only for 3x3, where a shortest solution is found at once.
  void _point() {
    _pointerCell = firstGame && !isSolved ? solveOptimal(board)?.first : null;
  }

  /// Tiles at home: not the empty space, whose tile is the Parked one.
  int _tilesHome() {
    final tiles = board.tiles;
    var home = 0;
    for (var i = 0; i < tiles.length; i++) {
      if (tiles[i] == i && i != board.blank) home++;
    }
    return home;
  }

  void _resetStuck() {
    _bestHome = _tilesHome();
    _bestAt = elapsed;
    _stuckDone = false;
  }

  void _changed() {
    _point();
    final home = _tilesHome();
    if (home > _bestHome) {
      _bestHome = home;
      _bestAt = elapsed;
    }
    if (isSolved) _stopClock();
    _game.elapsed = elapsed;
    onChanged?.call(_game);
    notifyListeners();
  }

  void _stopClock() {
    _clock.stop();
    _tick?.cancel();
    _tick = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _stopClock();
    super.dispose();
  }
}

/// Play time as m:ss.
String formatElapsed(Duration elapsed) {
  final seconds = (elapsed.inSeconds % 60).toString().padLeft(2, '0');
  return '${elapsed.inMinutes}:$seconds';
}
