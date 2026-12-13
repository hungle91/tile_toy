/// Values to tune without touching the code that reads them.
abstract final class AppConfig {
  /// How many consecutive Slides one Hint guides.
  static const hintSlides = 5;

  /// How long the optimal solver may search for a 4x4 Hint before the
  /// row-by-row solver answers instead.
  static const hintTimeLimit = Duration(milliseconds: 300);

  /// Per board size, the most Moves that still earn 3 and 2 stars, as a
  /// multiple of the Level's Par. Provisional until playtested: 4x4 Par is
  /// optimal and hard to near, 5x5 Par comes from the row-by-row solver and
  /// is already long.
  static const starParMultiples = {
    3: (three: 2.0, two: 3.0),
    4: (three: 2.5, two: 4.0),
    5: (three: 1.5, two: 2.5),
  };

  /// The free allowance of Hints per calendar day.
  static const freeHintsPerDay = 3;
}
