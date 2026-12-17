import 'package:flutter/foundation.dart';

/// The ad SDK as the app uses it: consent, the iOS tracking prompt, and one
/// interstitial and one rewarded ad at a time.
abstract interface class AdPlatform {
  /// Refreshes the consent info and shows the consent form where it is
  /// required. True once ads may be requested.
  Future<bool> gatherConsent();

  /// Whether ads may be requested under the consent as it stands now.
  Future<bool> canRequestAds();

  /// Whether the consent as it stands now allows analytics and crash
  /// reports. Stricter than [canRequestAds], which is also true after the
  /// player refuses.
  Future<bool> analyticsAllowed();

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

  /// Whether the device has a network connection. It says nothing about
  /// whether the Internet answers.
  ValueListenable<bool> get online;

  /// Whether a rewarded ad is loaded and can be shown.
  ValueListenable<bool> get rewardedReady;

  /// Loads a rewarded ad, unless a fresh one is loaded or loading.
  void loadRewarded();

  /// Shows the loaded rewarded ad and completes once it closes. [onReward]
  /// runs as soon as the ad reports completion, and not at all when it is
  /// skipped. False when no ad was shown.
  Future<bool> showRewarded(VoidCallback onReward);
}
