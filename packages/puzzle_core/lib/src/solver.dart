import 'board.dart';

/// A shortest solution of [board], counted in Moves: the cell to Slide at
/// each Move, always one tile at a time. Null when the board cannot be solved.
///
/// A* with Manhattan distance. Only for boards up to 3x3; larger ones have
/// too many states to search this way.
List<int>? solveOptimal(BoardState board) {
  if (board.size > 3) {
    throw ArgumentError('solveOptimal handles boards up to 3x3');
  }
  String keyOf(BoardState b) => b.tiles.join();

  final startKey = keyOf(board);
  final cost = {startKey: 0};
  final cameFrom = <String, (String, int)>{};
  // Open boards bucketed by cost so far + Manhattan distance. The estimate
  // never drops along a path, so buckets are visited in rising order.
  final open = <int, List<BoardState>>{
    board.manhattanDistance: [board],
  };
  var pending = 1;
  for (var estimate = board.manhattanDistance; pending > 0; estimate++) {
    final bucket = open[estimate];
    while (bucket != null && bucket.isNotEmpty) {
      final current = bucket.removeLast();
      pending--;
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
      for (var cell = 0; cell < current.size * current.size; cell++) {
        if (current.slideLength(cell) != 1) continue;
        final next = current.copy()..slide(cell);
        final nextKey = keyOf(next);
        final known = cost[nextKey];
        if (known != null && known <= moves + 1) continue;
        cost[nextKey] = moves + 1;
        cameFrom[nextKey] = (key, cell);
        (open[moves + 1 + next.manhattanDistance] ??= []).add(next);
        pending++;
      }
    }
  }
  return null;
}
