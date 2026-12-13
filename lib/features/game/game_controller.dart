import 'dart:async';
import 'dart:math' show Random;

import 'package:flutter/foundation.dart';
import 'package:puzzle_core/puzzle_core.dart';

/// Shuffle length per board size for Puzzles outside Journey.
/// First values, to be tuned by playtesting.
const shuffleMovesBySize = {3: 40, 4: 100, 5: 200};

/// A new Game on a Puzzle of [size], with a random seed when none is given.
Game startGame(int size, {int? seed}) => Game.start(
  size: size,
  seed: seed ?? Random().nextInt(1 << 32),
  shuffleMoves: shuffleMovesBySize[size]!,
);

/// Runs one Game and its clock, and tells listeners when either changes.
class GameController extends ChangeNotifier {
  /// Runs [game], new or restored. [onChanged] hears every change worth
  /// saving: each Slide, Undo and restart, and the clock stopping.
  GameController(Game game, {this.onChanged})
    : _game = game,
      _elapsedBefore = game.elapsed;

  final void Function(Game game)? onChanged;

  Game _game;

  /// Play time from before this controller ran the Game.
  Duration _elapsedBefore;
  final Stopwatch _clock = Stopwatch();
  Timer? _tick;
  bool _started = false;

  Game get game => _game;
  BoardState get board => _game.board;
  int get moves => _game.moves;
  bool get isSolved => _game.isSolved;
  bool get canUndo => _game.canUndo && !isSolved;
  Duration get elapsed => _elapsedBefore + _clock.elapsed;

  /// Slides the line at [index]. Returns the number of Moves made.
  /// The clock starts on the first touch, legal or not.
  int slide(int index) {
    if (isSolved) return 0;
    _started = true;
    resume();
    final made = _game.slide(index);
    if (made > 0) _changed();
    return made;
  }

  void undo() {
    if (!canUndo) return;
    _game.undo();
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
    _elapsedBefore = Duration.zero;
    _stopClock();
    _clock.reset();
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

  void _changed() {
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
    _stopClock();
    super.dispose();
  }
}

/// Play time as m:ss.
String formatElapsed(Duration elapsed) {
  final seconds = (elapsed.inSeconds % 60).toString().padLeft(2, '0');
  return '${elapsed.inMinutes}:$seconds';
}
