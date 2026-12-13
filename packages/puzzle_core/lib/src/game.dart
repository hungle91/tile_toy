import 'board.dart';
import 'shuffle.dart';

/// One play-through of one Puzzle: its board, Moves, time and Slide history.
class Game {
  /// Starts a new Game on the Puzzle given by [size], [seed] and
  /// [shuffleMoves].
  Game.start({
    required this.size,
    required this.seed,
    required this.shuffleMoves,
  }) : board = shuffle(size: size, seed: seed, shuffleMoves: shuffleMoves),
       _history = [];

  Game._(
    this.size,
    this.seed,
    this.shuffleMoves,
    this.board,
    this.moves,
    this.elapsed,
    this._history,
  );

  /// Restores a saved Game. Throws [FormatException] on malformed data.
  factory Game.fromJson(Map<String, dynamic> json) {
    try {
      if (json['shuffleVersion'] != shuffleVersion) {
        throw const FormatException('Unknown shuffleVersion');
      }
      final size = json['size'] as int;
      final history = (json['history'] as List).cast<int>().toList();
      if (history.any((cell) => cell < 0 || cell >= size * size)) {
        throw const FormatException('Invalid history');
      }
      return Game._(
        size,
        json['seed'] as int,
        json['shuffleMoves'] as int,
        BoardState.fromTiles(size, (json['tiles'] as List).cast<int>()),
        json['moves'] as int,
        Duration(milliseconds: json['elapsedMs'] as int),
        history,
      );
    } on TypeError {
      throw const FormatException('Invalid saved game');
    }
  }

  final int size;
  final int seed;
  final int shuffleMoves;
  final BoardState board;

  /// Moves made so far, counting undone ones too.
  int moves = 0;

  /// Play time so far. The app owns the clock and writes it here.
  Duration elapsed = Duration.zero;

  /// The empty cell before each Slide, oldest first.
  final List<int> _history;

  bool get isSolved => board.isSolved;
  bool get canUndo => _history.isNotEmpty;

  /// Slides the line from the tile at [index] toward the empty space.
  /// Returns the number of Moves made, 0 when the Slide is not legal.
  int slide(int index) {
    final blankBefore = board.blankIndex;
    final made = board.slide(index);
    if (made > 0) {
      _history.add(blankBefore);
      moves += made;
    }
    return made;
  }

  /// Steps back the last Slide. Its Moves are added to [moves] again.
  /// Returns the number of Moves made, 0 when there is nothing to undo.
  int undo() {
    if (_history.isEmpty) return 0;
    final made = board.slide(_history.removeLast());
    moves += made;
    return made;
  }

  Map<String, dynamic> toJson() => {
    'shuffleVersion': shuffleVersion,
    'size': size,
    'seed': seed,
    'shuffleMoves': shuffleMoves,
    'tiles': board.tiles,
    'moves': moves,
    'elapsedMs': elapsed.inMilliseconds,
    'history': _history,
  };
}
