// Frozen by docs/adr/0001: changing anything here changes every Puzzle.
// Only 32-bit operations, so a JavaScript port gives the same numbers.

const int _mask = 0xFFFFFFFF;

/// 32-bit multiply that stays exact when ints are JavaScript doubles.
int _imul(int a, int b) {
  final low = (a & 0xFFFF) * b;
  final high = ((a >>> 16) * b) & 0xFFFF;
  return (low + (high << 16)) & _mask;
}

/// Mulberry32 pseudo-random generator.
class Mulberry32 {
  Mulberry32(int seed) : _state = seed & _mask;

  int _state;

  /// The next value in 0 .. 2^32 - 1.
  int nextUint32() {
    _state = (_state + 0x6D2B79F5) & _mask;
    var t = _imul(_state ^ (_state >>> 15), _state | 1);
    t = ((t + _imul(t ^ (t >>> 7), t | 61)) & _mask) ^ t;
    return (t ^ (t >>> 14)) & _mask;
  }

  /// The next value in 0 .. [max] - 1, by modulo.
  int nextInt(int max) => nextUint32() % max;
}

/// FNV-1a 32-bit hash of the UTF-16 code units of [text].
///
/// Seed strings are ASCII, so code units equal bytes.
int fnv1a32(String text) {
  var hash = 0x811C9DC5;
  for (final unit in text.codeUnits) {
    hash = _imul(hash ^ unit, 0x01000193);
  }
  return hash;
}

/// The Daily Puzzle seed for a calendar date in the player's local time.
int dailySeed(DateTime date) {
  String two(int n) => n.toString().padLeft(2, '0');
  final year = date.year.toString().padLeft(4, '0');
  return fnv1a32('daily:$year-${two(date.month)}-${two(date.day)}');
}
