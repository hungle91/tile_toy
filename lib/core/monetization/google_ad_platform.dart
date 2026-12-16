import 'dart:async';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_platform.dart';

/// [AdPlatform] over AdMob and its UMP consent SDK. Ad requests carry no
/// consent flags of their own: the SDK reads the player's UMP choice and
/// serves non-personalized ads without consent.
class GoogleAdPlatform implements AdPlatform {
  /// Dev and debug builds always use Google's test ad units.
  GoogleAdPlatform()
    : _interstitialUnit = !kReleaseMode || appFlavor == 'dev'
          ? (defaultTargetPlatform == TargetPlatform.iOS
                ? 'ca-app-pub-3940256099942544/4411468910'
                : 'ca-app-pub-3940256099942544/1033173712')
          : (defaultTargetPlatform == TargetPlatform.iOS
                ? 'ca-app-pub-6788084596628041/4927089586'
                : 'ca-app-pub-6788084596628041/7457050005');

  final String _interstitialUnit;
  Future<void>? _initialized;
  InterstitialAd? _interstitial;
  bool _loading = false;
  bool _wanted = false;

  @override
  Future<bool> gatherConsent() async {
    final consent = ConsentInformation.instance;
    final updated = Completer<bool>();
    consent.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => updated.complete(true),
      (error) {
        debugPrint('Consent info update failed: ${error.message}');
        updated.complete(false);
      },
    );
    if (await updated.future) {
      await ConsentForm.loadAndShowConsentFormIfRequired((error) {
        if (error != null) debugPrint('Consent form failed: ${error.message}');
      });
    }
    // After a failed update, the choice from an earlier launch still holds.
    return consent.canRequestAds();
  }

  @override
  Future<bool> privacyOptionsRequired() async =>
      await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
      PrivacyOptionsRequirementStatus.required;

  @override
  Future<void> showPrivacyOptions() =>
      ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) debugPrint('Privacy form failed: ${error.message}');
      });

  @override
  Future<bool> trackingUndetermined() async =>
      await AppTrackingTransparency.trackingAuthorizationStatus ==
      TrackingStatus.notDetermined;

  @override
  Future<void> requestTracking() =>
      AppTrackingTransparency.requestTrackingAuthorization();

  @override
  void loadInterstitial() {
    _wanted = true;
    if (_interstitial != null || _loading) return;
    _loading = true;
    _initialized ??= MobileAds.instance.initialize();
    _initialized!.then(
      (_) => InterstitialAd.load(
        adUnitId: _interstitialUnit,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _loading = false;
            if (_wanted) {
              _interstitial = ad;
            } else {
              ad.dispose();
            }
          },
          onAdFailedToLoad: (error) {
            _loading = false;
            debugPrint('Interstitial failed to load: ${error.message}');
          },
        ),
      ),
      onError: (Object error) {
        _loading = false;
        // The next load starts the SDK again.
        _initialized = null;
        debugPrint('Ads failed to start: $error');
      },
    );
  }

  @override
  Future<bool> showInterstitial() async {
    final ad = _interstitial;
    if (ad == null) return false;
    _interstitial = null;
    final closed = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        closed.complete(true);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Interstitial failed to show: ${error.message}');
        ad.dispose();
        closed.complete(false);
      },
    );
    await ad.show();
    return closed.future;
  }

  @override
  void dropInterstitial() {
    _wanted = false;
    _interstitial?.dispose();
    _interstitial = null;
  }
}
