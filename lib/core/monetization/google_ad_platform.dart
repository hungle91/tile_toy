import 'dart:async';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_platform.dart';
import 'tcf_consent.dart';

/// [AdPlatform] over AdMob and its UMP consent SDK. Ad requests carry no
/// consent flags of their own: the SDK reads the player's UMP choice and
/// serves non-personalized ads without consent.
class GoogleAdPlatform implements AdPlatform {
  /// Dev and debug builds always use Google's test ad units.
  GoogleAdPlatform()
    : _interstitialUnit = _unit(
        test: (
          'ca-app-pub-3940256099942544/1033173712',
          'ca-app-pub-3940256099942544/4411468910',
        ),
        live: (
          'ca-app-pub-6788084596628041/7457050005',
          'ca-app-pub-6788084596628041/4927089586',
        ),
      ),
      _rewardedUnit = _unit(
        test: (
          'ca-app-pub-3940256099942544/5224354917',
          'ca-app-pub-3940256099942544/1712485313',
        ),
        live: (
          'ca-app-pub-6788084596628041/5760824950',
          'ca-app-pub-6788084596628041/7840881746',
        ),
      );

  /// The unit for this build and platform, from (Android, iOS) pairs.
  static String _unit({
    required (String, String) test,
    required (String, String) live,
  }) {
    final (android, ios) = !kReleaseMode || appFlavor == 'dev' ? test : live;
    return defaultTargetPlatform == TargetPlatform.iOS ? ios : android;
  }

  /// A loaded ad expires after an hour.
  static const _adLifetime = Duration(hours: 1);

  final String _interstitialUnit;
  final String _rewardedUnit;
  Future<void>? _initialized;
  InterstitialAd? _interstitial;
  bool _loading = false;
  bool _wanted = false;
  RewardedAd? _rewarded;
  Timer? _rewardedExpiry;
  bool _loadingRewarded = false;

  @override
  final ValueNotifier<bool> rewardedReady = ValueNotifier(false);

  @override
  late final ValueNotifier<bool> online = _watchNetwork();

  /// Online until the device says otherwise, so a failing check hides
  /// nothing.
  static ValueNotifier<bool> _watchNetwork() {
    final online = ValueNotifier(true);
    void update(List<ConnectivityResult> results) =>
        online.value = !results.contains(ConnectivityResult.none);
    void failed(Object error) => debugPrint('Network check failed: $error');
    final connectivity = Connectivity();
    connectivity.onConnectivityChanged.listen(update, onError: failed);
    connectivity.checkConnectivity().then(update, onError: failed);
    return online;
  }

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
  Future<bool> canRequestAds() => ConsentInformation.instance.canRequestAds();

  static const _consent = MethodChannel('tile_toy/consent');

  /// Reads the TCF data the UMP form stored. If it cannot be read, analytics
  /// stays off.
  @override
  Future<bool> analyticsAllowed() async {
    if (!await canRequestAds()) return false;
    try {
      final tcf = await _consent.invokeMapMethod<String, Object?>('tcf');
      return tcfAllowsAnalytics(
        gdprApplies: tcf?['gdprApplies'] as int?,
        purposeConsents: tcf?['purposeConsents'] as String?,
      );
    } on Exception catch (error) {
      debugPrint('TCF data unreadable: $error');
      return false;
    }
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
    _whenStarted(
      () => InterstitialAd.load(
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
      failed: () => _loading = false,
    );
  }

  /// Runs [load] once the SDK has started.
  void _whenStarted(
    Future<void> Function() load, {
    required VoidCallback failed,
  }) {
    _initialized ??= MobileAds.instance.initialize();
    _initialized!.then(
      (_) => load(),
      onError: (Object error) {
        failed();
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
    ad.fullScreenContentCallback = _closing('Interstitial', closed);
    await ad.show();
    return closed.future;
  }

  /// Disposes a full-screen ad once it is gone, completing [closed] with
  /// whether it was on screen.
  FullScreenContentCallback<T> _closing<T extends AdWithoutView>(
    String kind,
    Completer<bool> closed,
  ) => FullScreenContentCallback(
    onAdDismissedFullScreenContent: (ad) {
      ad.dispose();
      closed.complete(true);
    },
    onAdFailedToShowFullScreenContent: (ad, error) {
      debugPrint('$kind failed to show: ${error.message}');
      ad.dispose();
      closed.complete(false);
    },
  );

  @override
  void dropInterstitial() {
    _wanted = false;
    _interstitial?.dispose();
    _interstitial = null;
  }

  @override
  void loadRewarded() {
    if (_rewarded != null || _loadingRewarded) return;
    _loadingRewarded = true;
    _whenStarted(
      () => RewardedAd.load(
        adUnitId: _rewardedUnit,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _loadingRewarded = false;
            _rewarded = ad;
            _rewardedExpiry = Timer(_adLifetime, () {
              _takeRewarded()?.dispose();
              loadRewarded();
            });
            rewardedReady.value = true;
          },
          onAdFailedToLoad: (error) {
            _loadingRewarded = false;
            debugPrint('Rewarded ad failed to load: ${error.message}');
          },
        ),
      ),
      failed: () => _loadingRewarded = false,
    );
  }

  @override
  Future<bool> showRewarded(VoidCallback onReward) async {
    final ad = _takeRewarded();
    if (ad == null) return false;
    final closed = Completer<bool>();
    ad.fullScreenContentCallback = _closing('Rewarded ad', closed);
    await ad.show(onUserEarnedReward: (_, _) => onReward());
    return closed.future;
  }

  /// Hands over the loaded rewarded ad, leaving none ready.
  RewardedAd? _takeRewarded() {
    final ad = _rewarded;
    _rewarded = null;
    _rewardedExpiry?.cancel();
    rewardedReady.value = false;
    return ad;
  }
}
