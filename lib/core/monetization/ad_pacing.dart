import '../config.dart';

/// What one Session counts: the solved Games and ads the interstitial rules
/// use, and whether the Shop icon has wiggled. A Session lives in memory only,
/// so a cold launch starts a new one.
class AdSession {
  AdSession({this._now = DateTime.now});

  final DateTime Function() _now;
  int _solved = 0;
  int? _solvedSinceInterstitial;
  DateTime? _lastAd;
  DateTime? _hiddenAt;
  bool _shopWiggled = false;

  /// Solved Games in this Session, the First Game not counted.
  int get solved => _solved;

  /// Solved Games since this Session's last interstitial, or null before it.
  int? get solvedSinceInterstitial => _solvedSinceInterstitial;

  /// When the last ad of any kind closed, across Sessions.
  DateTime? get lastAd => _lastAd;

  void gameSolved() {
    _solved++;
    if (_solvedSinceInterstitial case final n?) {
      _solvedSinceInterstitial = n + 1;
    }
  }

  void interstitialShown() {
    _solvedSinceInterstitial = 0;
    _lastAd = _now();
  }

  void rewardedShown() => _lastAd = _now();

  /// True the first time it is asked in a Session: the Shop icon may wiggle.
  bool takeShopWiggle() {
    if (_shopWiggled) return false;
    return _shopWiggled = true;
  }

  void appHidden() => _hiddenAt = _now();

  void appShown() {
    final hiddenAt = _hiddenAt;
    _hiddenAt = null;
    if (hiddenAt != null &&
        _now().difference(hiddenAt) > AppConfig.sessionEndsAfter) {
      _solved = 0;
      _solvedSinceInterstitial = null;
      _shopWiggled = false;
    }
  }
}

/// Whether leaving Results now may show an interstitial.
bool isInterstitialDue(
  AdSession session, {
  required DateTime now,
  required DateTime firstLaunch,
  required bool fullVersion,
}) {
  if (fullVersion) return false;
  if (now.difference(firstLaunch) < AppConfig.adFreeAfterFirstLaunch) {
    return false;
  }
  final enoughGames = switch (session.solvedSinceInterstitial) {
    null => session.solved >= AppConfig.firstInterstitialGame,
    final n => n >= AppConfig.gamesBetweenInterstitials,
  };
  final lastAd = session.lastAd;
  return enoughGames &&
      (lastAd == null || now.difference(lastAd) >= AppConfig.timeBetweenAds);
}
