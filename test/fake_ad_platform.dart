import 'dart:async';

import 'package:tile_toy/core/monetization/ad_platform.dart';
import 'package:tile_toy/core/monetization/ads_service.dart';
import 'package:tile_toy/core/progress/save_service.dart';

/// An ad SDK whose answers the test sets.
class FakeAdPlatform implements AdPlatform {
  bool consent = true;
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

  @override
  Future<bool> gatherConsent() async => consent;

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
}

/// Ads over a [FakeAdPlatform], for tests that only need the app up.
AdsService fakeAds(SaveService save, [FakeAdPlatform? platform]) =>
    AdsService(platform: platform ?? FakeAdPlatform(), save: save);
