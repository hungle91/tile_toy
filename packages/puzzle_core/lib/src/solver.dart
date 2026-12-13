import 'dart:async';
import 'dart:typed_data';

import 'board.dart';

/// A shortest solution of [board], counted in Moves: the cell to Slide at
/// each Move, always one tile at a time. Null when the board cannot be solved.
///
/// Throws [TimeoutException] when the search takes longer than [timeLimit],
/// so a solution is never partial. Without a limit the hardest 4x4 boards
/// take minutes.
///
/// Boards up to 3x3 use A* with Manhattan distance. 4x4 uses IDA* with
/// Manhattan distance plus linear conflict. Larger boards have too many
/// states to search this way.
List<int>? solveOptimal(BoardState board, {Duration? timeLimit}) {
  if (board.size > 4) {
    throw ArgumentError('solveOptimal handles boards up to 4x4');
  }
  if (!_isSolvable(board)) return null;
  final clock = Stopwatch()..start();
  void checkTime() {
    if (timeLimit != null && clock.elapsed >= timeLimit) {
      throw TimeoutException('No solution within the time limit', timeLimit);
    }
  }

  return board.size < 4
      ? _aStar(board, checkTime)
      : _IdaStar(board, checkTime).solve();
}

/// A solution of [board] found fast on any size, not a shortest one: the cell
/// to Slide at each Move, always one tile at a time. Null when the board
/// cannot be solved.
///
/// Fills the bottom row, then the left column, of the square still unsolved,
/// until the 3x3 corner around the empty space's home, top-right, is left for
/// [solveOptimal]. Each tile takes the fewest
/// Moves that bring it home past the tiles already placed; the last two of a
/// line go in together, as neither fits alone.
///
/// 1,000 random 5x5 boards took 2.5 ms each at the median and 30 ms at worst,
/// compiled ahead of time on a desktop.
List<int>? solveRowByRow(BoardState board) {
  if (board.size <= 3) return solveOptimal(board);
  if (!_isSolvable(board)) return null;
  return _RowByRow(board.copy()).solve();
}

/// Every Move swaps the empty space with one tile and takes it one cell
/// nearer to or farther from its home, the top-right cell. So the number of
/// pairs out of order plus that distance stays even on every board the solved
/// one can reach, and those are half of all boards.
bool _isSolvable(BoardState board) {
  final size = board.size;
  final cells = size * size;
  var parity = board.blankIndex ~/ size + size - 1 - board.blankIndex % size;
  for (var i = 0; i < cells; i++) {
    for (var j = i + 1; j < cells; j++) {
      if (board[i] > board[j]) parity++;
    }
  }
  return parity.isEven;
}

List<int> _aStar(BoardState board, void Function() checkTime) {
  String keyOf(BoardState b) => b.tiles.join();

  final startKey = keyOf(board);
  final cost = {startKey: 0};
  final cameFrom = <String, (String, int)>{};
  // Open boards bucketed by cost so far + Manhattan distance. The estimate
  // never drops along a path, so buckets are visited in rising order.
  final open = <int, List<BoardState>>{
    board.manhattanDistance: [board],
  };
  for (var estimate = board.manhattanDistance; ; estimate++) {
    final bucket = open[estimate];
    while (bucket != null && bucket.isNotEmpty) {
      final current = bucket.removeLast();
      final key = keyOf(current);
      final moves = cost[key]!;
      if (moves + current.manhattanDistance != estimate) continue;
      if (current.isSolved) {
        final solution = <int>[];
        for (var step = cameFrom[key]; step != null; step = cameFrom[step.$1]) {
          solution.add(step.$2);
        }
        return solution.reversed.toList();
      }
      checkTime();
      for (var cell = 0; cell < current.size * current.size; cell++) {
        if (current.slideLength(cell) != 1) continue;
        final next = current.copy()..slide(cell);
        final nextKey = keyOf(next);
        final known = cost[nextKey];
        if (known != null && known <= moves + 1) continue;
        cost[nextKey] = moves + 1;
        cameFrom[nextKey] = (key, cell);
        (open[moves + 1 + next.manhattanDistance] ??= []).add(next);
      }
    }
  }
}

/// IDA*: depth-first searches under a rising bound on Moves so far +
/// estimate, so memory stays small however many boards are visited.
class _IdaStar {
  _IdaStar(this.board, this.checkTime)
    : size = board.size,
      cells = board.size * board.size,
      blank = board.blank,
      tiles = Uint8List.fromList(board.tiles),
      neighbors = _neighbors(board.size),
      homeInLine = _homeInLine(board.size, board.blank),
      conflicts = _conflicts(board.size);

  final BoardState board;
  final void Function() checkTime;
  final int size;
  final int cells;
  final int blank;
  final Uint8List tiles;
  final List<Uint8List> neighbors;

  /// Per line (rows, then columns) and tile: the tile's home position in that
  /// line, or [size] when the tile belongs elsewhere or is the empty space.
  final Uint8List homeInLine;

  /// Linear conflict of a line, keyed by the [homeInLine] of its cells as
  /// digits in base size + 1.
  final Uint8List conflicts;

  final solution = <int>[];
  var bound = 0;
  var nextBound = 0;
  var visited = 0;

  List<int> solve() {
    var estimate = board.manhattanDistance;
    for (var line = 0; line < 2 * size; line++) {
      estimate += conflict(line);
    }
    nextBound = estimate;
    do {
      bound = nextBound;
      nextBound = 1 << 30;
    } while (!search(0, estimate, board.blankIndex, -1));
    return solution.reversed.toList();
  }

  /// Whether the board with [empty] as its empty space, reached in [moves]
  /// Moves from the cell [previous], can be solved within [bound].
  bool search(int moves, int estimate, int empty, int previous) {
    if (moves + estimate > bound) {
      if (moves + estimate < nextBound) nextBound = moves + estimate;
      return false;
    }
    if (estimate == 0) return true;
    if ((visited++ & 0xFFF) == 0) checkTime();
    for (final cell in neighbors[empty]) {
      if (cell == previous) continue;
      final tile = tiles[cell];
      final vertical = (cell - empty).abs() == size;
      final home = vertical ? tile ~/ size : tile % size;
      final from = vertical ? cell ~/ size : cell % size;
      final to = vertical ? empty ~/ size : empty % size;
      var next = estimate + (to - home).abs() - (from - home).abs();
      // Only the tile's home row or column can gain or lose a conflict, and
      // only when the tile enters or leaves it.
      final line = vertical ? home : size + home;
      final crossesHome = home == from || home == to;
      if (crossesHome) next -= conflict(line);
      tiles[empty] = tile;
      tiles[cell] = blank;
      if (crossesHome) next += conflict(line);
      final found = search(moves + 1, next, cell, empty);
      tiles[cell] = tile;
      tiles[empty] = blank;
      if (found) {
        solution.add(cell);
        return true;
      }
    }
    return false;
  }

  int conflict(int line) {
    final step = line < size ? 1 : size;
    var cell = line < size ? line * size : line - size;
    var key = 0;
    for (var i = 0; i < size; i++, cell += step) {
      key = key * (size + 1) + homeInLine[line * cells + tiles[cell]];
    }
    return conflicts[key];
  }

  static Uint8List _homeInLine(int size, int blank) {
    final cells = size * size;
    final homes = Uint8List(2 * size * cells)
      ..fillRange(0, 2 * size * cells, size);
    for (var tile = 0; tile < cells; tile++) {
      if (tile == blank) continue;
      homes[(tile ~/ size) * cells + tile] = tile % size;
      homes[(size + tile % size) * cells + tile] = tile ~/ size;
    }
    return homes;
  }

  /// Two Moves for every tile that has to leave its home line to let another
  /// pass: all the line's own tiles but the most that are already in order.
  static Uint8List _conflicts(int size) {
    var keys = 1;
    for (var i = 0; i < size; i++) {
      keys *= size + 1;
    }
    final conflicts = Uint8List(keys);
    for (var key = 0; key < keys; key++) {
      // For each of the line's own tiles, read from the last cell back to
      // the first: how many tiles from it onward are in order with it.
      final homes = <int>[];
      final inOrder = <int>[];
      var most = 0;
      for (var rest = key, i = 0; i < size; i++, rest ~/= size + 1) {
        final home = rest % (size + 1);
        if (home == size) continue;
        var count = 1;
        for (var j = 0; j < homes.length; j++) {
          if (homes[j] > home && inOrder[j] >= count) count = inOrder[j] + 1;
        }
        homes.add(home);
        inOrder.add(count);
        if (count > most) most = count;
      }
      conflicts[key] = 2 * (homes.length - most);
    }
    return conflicts;
  }
}

class _RowByRow {
  _RowByRow(this.board)
    : size = board.size,
      cells = board.size * board.size,
      neighbors = _neighbors(board.size),
      placed = List.filled(board.size * board.size, false);

  final BoardState board;
  final int size;
  final int cells;
  final List<Uint8List> neighbors;
  final List<bool> placed;
  final solution = <int>[];

  List<int> solve() {
    for (var first = 0; first < size - 3; first++) {
      final bottom = size - 1 - first;
      fill([for (var col = first; col < size; col++) bottom * size + col]);
      fill([for (var row = bottom - 1; row >= 0; row--) row * size + first]);
    }
    final offset = size - 3;
    final corner = BoardState.fromTiles(3, [
      for (var row = 0; row < 3; row++)
        for (var col = offset; col < size; col++)
          board[row * size + col] ~/ size * 3 +
              board[row * size + col] % size -
              offset,
    ]);
    for (final cell in solveOptimal(corner)!) {
      solution.add(cell ~/ 3 * size + cell % 3 + offset);
    }
    return solution;
  }

  void fill(List<int> line) {
    for (final home in line.take(line.length - 2)) {
      place([home]);
    }
    place(line.sublist(line.length - 2));
  }

  /// Brings the tiles of [homes] home in the fewest Moves that leave the
  /// placed tiles alone, by breadth-first search over where those tiles and
  /// the empty space are.
  void place(List<int> homes) {
    var states = cells;
    var start = 0;
    var goal = 0;
    for (final home in homes.reversed) {
      states *= cells;
      start = start * cells + board.tiles.indexOf(home);
      goal = goal * cells + home;
    }
    start = start * cells + board.blankIndex;

    // The empty space of a state is the cell that was slid to reach it.
    final cameFrom = Int32List(states)..fillRange(0, states, -1);
    cameFrom[start] = start;
    final queue = [start];
    var state = start;
    for (var head = 0; state ~/ cells != goal; state = queue[++head]) {
      final empty = state % cells;
      for (final cell in neighbors[empty]) {
        if (placed[cell]) continue;
        var next = cell;
        for (
          var rest = state ~/ cells, unit = cells;
          unit < states;
          rest ~/= cells, unit *= cells
        ) {
          next += (rest % cells == cell ? empty : rest % cells) * unit;
        }
        if (cameFrom[next] != -1) continue;
        cameFrom[next] = state;
        queue.add(next);
      }
    }

    final slides = <int>[];
    for (; state != start; state = cameFrom[state]) {
      slides.add(state % cells);
    }
    for (final cell in slides.reversed) {
      board.slide(cell);
      solution.add(cell);
    }
    for (final home in homes) {
      placed[home] = true;
    }
  }
}

List<Uint8List> _neighbors(int size) => [
  for (var cell = 0; cell < size * size; cell++)
    Uint8List.fromList([
      if (cell >= size) cell - size,
      if (cell < size * (size - 1)) cell + size,
      if (cell % size > 0) cell - 1,
      if (cell % size < size - 1) cell + 1,
    ]),
];
