/// The toy's sounds. Playing never waits and never fails: a sound that
/// cannot play is skipped.
abstract interface class AudioService {
  /// A Slide, one of several variants at a slightly different pitch.
  void click();

  /// A tile let go halfway, bouncing back.
  void clack();

  /// A tap on a tile that cannot move.
  void stuck();

  /// The Puzzle is solved.
  void snap();
}
