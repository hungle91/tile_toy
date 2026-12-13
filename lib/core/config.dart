/// Values to tune without touching the code that reads them.
abstract final class AppConfig {
  /// How many consecutive Slides one Hint guides.
  static const hintSlides = 5;

  /// How long the optimal solver may search for a 4x4 Hint before the
  /// row-by-row solver answers instead.
  static const hintTimeLimit = Duration(milliseconds: 300);

  /// The free allowance of Hints per calendar day.
  static const freeHintsPerDay = 3;
}
