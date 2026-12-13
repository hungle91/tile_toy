import 'dart:math' show min;

import 'board.dart';
import 'random.dart';

/// Version of the frozen Shuffle algorithm. See docs/adr/0001 and 0002.
///
/// Any change to the generator, to how a Move is picked or to the reseed rule
/// needs a new version here, and the old one must keep working.
const int shuffleVersion = 2;

/// The starting board of a Puzzle: [shuffleMoves] random legal Moves from the
/// solved board, never undoing the previous Move.
///
/// When the result is solved, or closer to solved than
/// `min(shuffleMoves ~/ 4, size²)` by Manhattan distance, the Shuffle runs
/// again with seed + 1.
BoardState shuffle({
  required int size,
  required int seed,
  required int shuffleMoves,
}) {
  if (size < 2 || shuffleMoves < 1) {
    throw ArgumentError('size must be >= 2 and shuffleMoves >= 1');
  }
  var currentSeed = seed & 0xFFFFFFFF;
  while (true) {
    final board = _walk(size, currentSeed, shuffleMoves);
    if (_isFarEnough(board, shuffleMoves)) return board;
    currentSeed = (currentSeed + 1) & 0xFFFFFFFF;
  }
}

/// Whether the Shuffle keeps [seed]: its first walk passes the minimum
/// distance check, so no reseed happens.
bool shuffleKeepsSeed({
  required int size,
  required int seed,
  required int shuffleMoves,
}) => _isFarEnough(_walk(size, seed & 0xFFFFFFFF, shuffleMoves), shuffleMoves);

bool _isFarEnough(BoardState board, int shuffleMoves) =>
    !board.isSolved &&
    board.manhattanDistance >= min(shuffleMoves ~/ 4, board.size * board.size);

BoardState _walk(int size, int seed, int shuffleMoves) {
  final random = Mulberry32(seed);
  final board = BoardState.solved(size);
  var previousBlank = -1;
  for (var i = 0; i < shuffleMoves; i++) {
    final blank = board.blankIndex;
    // Candidate cells in a fixed order: above, below, left, right of the
    // empty space. The order is part of the frozen algorithm.
    final candidates = [
      if (blank >= size) blank - size,
      if (blank < size * (size - 1)) blank + size,
      if (blank % size > 0) blank - 1,
      if (blank % size < size - 1) blank + 1,
    ]..remove(previousBlank);
    previousBlank = blank;
    board.slide(candidates[random.nextInt(candidates.length)]);
  }
  return board;
}
