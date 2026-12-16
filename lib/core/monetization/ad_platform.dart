/// The ad SDK as the app uses it: consent, the iOS tracking prompt and one
/// interstitial at a time.
abstract interface class AdPlatform {
  /// Refreshes the consent info and shows the consent form where it is
  /// required. True once ads may be requested.
  Future<bool> gatherConsent();

  /// Whether the player must be able to open the consent form again.
  Future<bool> privacyOptionsRequired();

  Future<void> showPrivacyOptions();

  /// Whether the iOS tracking prompt has yet to be answered. False on
  /// Android.
  Future<bool> trackingUndetermined();

  Future<void> requestTracking();

  /// Loads an interstitial, unless one is loaded or loading.
  void loadInterstitial();

  /// Shows the loaded interstitial and completes once it closes. False when
  /// none was ready.
  Future<bool> showInterstitial();

  /// Throws away the loaded interstitial.
  void dropInterstitial();
}
