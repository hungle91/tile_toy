import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:tile_toy/core/monetization/ad_platform.dart';
import 'package:tile_toy/core/monetization/ads_service.dart';
import 'package:tile_toy/core/progress/save_service.dart';

/// An ad SDK whose answers the test sets.
class FakeAdPlatform implements AdPlatform {
  bool consent = true;

  /// Whether the consent's purposes allow analytics, when ads are allowed.
  bool analyticsConsent = true;
  bool privacyOptions = false;
  bool trackingAsked = true;
  bool loaded = false;
  int loads = 0;
  int shown = 0;
  int trackingRequests = 0;
  int privacyForms = 0;

  /// Whether showing an interstitial throws, like a broken SDK.
  bool failing = false;

  /// While set, a shown interstitial stays open until it completes.
  Completer<void>? closing;

  int rewardedLoads = 0;
  int rewardedShows = 0;

  /// Whether a rewarded load gets an ad; false like being offline.
  bool rewardedFills = true;

  /// Whether the player watches a rewarded ad to its reward.
  bool watched = true;

  @override
  final ValueNotifier<bool> rewardedReady = ValueNotifier(false);

  @override
  final ValueNotifier<bool> online = ValueNotifier(true);

  @override
  Future<bool> gatherConsent() async => consent;

  @override
  Future<bool> canRequestAds() async => consent;

  @override
  Future<bool> analyticsAllowed() async => consent && analyticsConsent;

  @override
  Future<bool> privacyOptionsRequired() async => privacyOptions;

  @override
  Future<void> showPrivacyOptions() async => privacyForms++;

  @override
  Future<bool> trackingUndetermined() async => !trackingAsked;

  @override
  Future<void> requestTracking() async {
    trackingRequests++;
    trackingAsked = true;
  }

  @override
  void loadInterstitial() {
    if (loaded) return;
    loads++;
    loaded = true;
  }

  @override
  Future<bool> showInterstitial() async {
    if (failing) throw Exception('SDK broke');
    if (!loaded) return false;
    loaded = false;
    shown++;
    await closing?.future;
    return true;
  }

  @override
  void dropInterstitial() => loaded = false;

  @override
  void loadRewarded() {
    if (rewardedReady.value) return;
    rewardedLoads++;
    rewardedReady.value = rewardedFills;
  }

  @override
  Future<bool> showRewarded(VoidCallback onReward) async {
    if (failing) throw Exception('SDK broke');
    if (!rewardedReady.value) return false;
    rewardedReady.value = false;
    rewardedShows++;
    if (watched) onReward();
    await closing?.future;
    return true;
  }
}

/// Ads over a [FakeAdPlatform], for tests that only need the app up.
AdsService fakeAds(SaveService save, [FakeAdPlatform? platform]) =>
    AdsService(platform: platform ?? FakeAdPlatform(), save: save);
