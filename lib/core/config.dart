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

  /// Shuffle length per board size for Puzzles outside Journey.
  /// First values, to be tuned by playtesting.
  static const shuffleMovesBySize = {3: 40, 4: 100, 5: 200};

  /// the First Game: a 3x3 Puzzle whose seed and Shuffle length give
  /// a shortest solution of exactly 6 Moves.
  static const firstGameSeed = 1;
  static const firstGameShuffleMoves = 6;

  /// The picture of Quick play and the First Game.
  static const quickPlayImageId = 'quick_play';

  /// Play time without more tiles at home after which a Game is stuck.
  static const stuckAfter = Duration(minutes: 3);

  /// The longest side, in pixels, a picked photo is decoded at.
  static const photoDecodeMaxSide = 4096;

  /// The side, in pixels, of the square a Photo is scaled down to.
  static const photoSide = 1024;

  /// How far the crop screen zooms in, as a multiple of the zoom at which
  /// the photo just covers the frame.
  static const photoMaxZoom = 4.0;

  /// The free allowance of Hints per calendar day.
  static const freeHintsPerDay = 3;

  /// The Hints one rewarded ad adds to today's allowance.
  static const rewardedHints = 3;

  /// The free allowance of new Photos in My Collection per calendar day.
  static const freePhotosPerDay = 1;

  /// The JPEG quality, 1 to 100, a Photo is stored at.
  static const photoJpegQuality = 90;

  /// The Full Version's product id, the same in Play Console and App Store
  /// Connect.
  static const fullVersionProductId = 'full_version';

  /// The solved Game of a Session after which the first interstitial may
  /// show.
  static const firstInterstitialGame = 4;

  /// Solved Games between two interstitials.
  static const gamesBetweenInterstitials = 3;

  /// The least time between an interstitial and the last ad, rewarded ads
  /// included.
  static const timeBetweenAds = Duration(minutes: 4);

  /// How long after the first launch no interstitial shows.
  static const adFreeAfterFirstLaunch = Duration(hours: 24);

  /// Time in the background after which a new Session starts.
  static const sessionEndsAfter = Duration(minutes: 30);
}
