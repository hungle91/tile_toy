/// An N×N board with one empty space.
///
/// Cells are indexed row by row from the top-left. Tile `i` belongs at cell
/// `i`; the value [blank] marks the empty space, which belongs at the top-right
/// cell, `size - 1`. Its tile waits in the Parking slot (docs/adr/0002).
class BoardState {
  BoardState.solved(this.size)
    : assert(size >= 2),
      _tiles = List.generate(size * size, (i) => i),
      _blankIndex = size - 1;

  /// Builds a board from saved [tiles]. Throws [FormatException] unless
  /// [tiles] holds every value from 0 to size² - 1 exactly once.
  factory BoardState.fromTiles(int size, List<int> tiles) {
    final count = size * size;
    if (size < 2 || tiles.length != count || tiles.toSet().length != count) {
      throw const FormatException('Invalid board');
    }
    if (tiles.any((t) => t < 0 || t >= count)) {
      throw const FormatException('Invalid board');
    }
    return BoardState._(size, List.of(tiles), tiles.indexOf(size - 1));
  }

  BoardState._(this.size, this._tiles, this._blankIndex);

  final int size;
  final List<int> _tiles;
  int _blankIndex;

  /// The value that marks the empty space.
  int get blank => size - 1;

  /// The cell that is empty now.
  int get blankIndex => _blankIndex;

  /// The tile value at each cell.
  List<int> get tiles => List.unmodifiable(_tiles);

  int operator [](int index) => _tiles[index];

  BoardState copy() => BoardState._(size, List.of(_tiles), _blankIndex);

  bool get isSolved {
    for (var i = 0; i < _tiles.length; i++) {
      if (_tiles[i] != i) return false;
    }
    return true;
  }

  /// How many Moves a Slide started at [index] would make: the tiles from
  /// [index] to the empty space. 0 when [index] is the empty space or not in
  /// its row or column.
  int slideLength(int index) {
    if (index < 0 || index >= _tiles.length || index == _blankIndex) return 0;
    if (index ~/ size == _blankIndex ~/ size) {
      return (index - _blankIndex).abs();
    }
    if (index % size == _blankIndex % size) {
      return (index - _blankIndex).abs() ~/ size;
    }
    return 0;
  }

  /// Slides the tile at [index], and every tile between it and the empty
  /// space, one cell toward the empty space. Returns the number of Moves made,
  /// 0 when the Slide is not legal.
  int slide(int index) {
    final length = slideLength(index);
    if (length == 0) return 0;
    final step = (index - _blankIndex) ~/ length;
    for (var cell = _blankIndex; cell != index; cell += step) {
      _tiles[cell] = _tiles[cell + step];
    }
    _tiles[index] = blank;
    _blankIndex = index;
    return length;
  }

  /// Sum over all tiles of the row and column distance to their home cell.
  int get manhattanDistance {
    var total = 0;
    for (var i = 0; i < _tiles.length; i++) {
      final tile = _tiles[i];
      if (tile == blank) continue;
      total +=
          (i ~/ size - tile ~/ size).abs() + (i % size - tile % size).abs();
    }
    return total;
  }
}
