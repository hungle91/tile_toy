abstract interface class HapticService {
  /// A tile stops.
  void light();

  /// A tile bounces back or cannot move.
  void medium();

  /// The Puzzle is solved.
  void winPattern();
}
