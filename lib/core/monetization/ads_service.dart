import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../analytics/analytics_event.dart';
import '../analytics/analytics_service.dart';
import '../progress/save_service.dart';
import 'ad_pacing.dart';
import 'ad_platform.dart';

/// Consent, interstitials and rewarded ads, by the rules in the spec's Monetization
/// section. It lives as long as the app.
class AdsService {
  AdsService({
    required this.platform,
    required this.save,
    this.analytics = const NoopAnalyticsService(),
    DateTime Function() now = DateTime.now,
  }) : _now = now,
       _session = AdSession(now: now);

  final AdPlatform platform;
  final SaveService save;
  final AnalyticsService analytics;
  final DateTime Function() _now;
  final AdSession _session;
  AppLifecycleListener? _lifecycle;
  bool _canRequestAds = false;
  bool _rewardedWanted = false;

  /// Whether Settings offers the consent form again.
  final privacyOptionsRequired = ValueNotifier(false);

  /// Whether the player's consent allows collecting analytics: false until
  /// the consent check is done, and again if it fails. Where GDPR applies,
  /// ads may load while this stays false.
  final consent = ValueNotifier(false);

  /// Runs on each cold launch. Without consent, or when the consent info
  /// cannot be refreshed, no ad loads until the next launch.
  Future<void> start() async {
    _lifecycle ??= AppLifecycleListener(
      onHide: _session.appHidden,
      onShow: _session.appShown,
    );
    save.addListener(_dropForFullVersion);
    try {
      _canRequestAds = await platform.gatherConsent();
      consent.value = await platform.analyticsAllowed();
      privacyOptionsRequired.value = await platform.privacyOptionsRequired();
    } on Exception catch (error) {
      debugPrint('Consent failed: $error');
    }
    _load();
    // One asked for while consent was still unknown.
    if (_canRequestAds && _rewardedWanted) platform.loadRewarded();
  }

  /// Opens the consent form again. Analytics follows what the player chose.
  Future<void> showPrivacyOptions() async {
    await platform.showPrivacyOptions();
    try {
      consent.value = await platform.analyticsAllowed();
    } on Exception catch (error) {
      debugPrint('Consent check failed: $error');
    }
  }

  /// Whether an offer of a rewarded ad can be taken now: one is loaded, and
  /// the device is online. A loaded ad would still play offline.
  ValueListenable<bool> get rewardedReady => _offerReady;

  late final ValueNotifier<bool> _offerReady = _watchOffer();

  ValueNotifier<bool> _watchOffer() {
    final ready = ValueNotifier(false);
    void update() =>
        ready.value = platform.rewardedReady.value && platform.online.value;
    Listenable.merge([platform.rewardedReady, platform.online])
        .addListener(update);
    update();
    return ready;
  }

  /// Loads a rewarded ad for an offer, now or once consent allows ads.
  void loadRewarded() {
    _rewardedWanted = true;
    if (_canRequestAds) platform.loadRewarded();
  }

  /// Shows the rewarded ad the player asked for. [onReward] runs as soon as
  /// the ad reports completion; true when it did. [placement] names the offer
  /// for analytics. Never throws.
  Future<bool> showRewarded(
    VoidCallback onReward, {
    required String placement,
  }) async {
    var rewarded = false;
    try {
      final shown = await platform.showRewarded(() {
        rewarded = true;
        onReward();
      });
      if (shown) {
        _session.rewardedShown();
        analytics.log(
          AnalyticsEvent.adShown(type: 'rewarded', placement: placement),
        );
      }
    } on Exception catch (error) {
      debugPrint('Rewarded ad failed: $error');
    }
    // The next offer finds one ready, and a failed load is tried again.
    loadRewarded();
    return rewarded;
  }

  /// True once a Session: the Shop icon on Home may wiggle now.
  bool takeShopWiggle() => _session.takeShopWiggle();

  /// Counts a Game whose Results showed. The First Game does not count.
  void gameSolved() => _session.gameSolved();

  /// Whether leaving Results now would show an interstitial.
  bool get interstitialDue => isInterstitialDue(
    _session,
    now: _now(),
    firstLaunch: save.firstLaunch,
    fullVersion: save.fullVersion,
  );

  /// Shows an interstitial when one is due, and completes once it closes.
  /// On iOS the tracking prompt shows in place of the first one. Never
  /// throws: a failing SDK must not keep the player on Results.
  Future<void> beforeLeavingResults() async {
    if (!interstitialDue) return;
    try {
      if (await platform.trackingUndetermined()) {
        await platform.requestTracking();
        _session.interstitialShown();
        return;
      }
      if (await platform.showInterstitial()) {
        _session.interstitialShown();
        analytics.log(
          AnalyticsEvent.adShown(
            type: 'interstitial',
            placement: 'results_exit',
          ),
        );
      }
    } on Exception catch (error) {
      debugPrint('Interstitial failed: $error');
    }
    // Also after a skip, so a load that failed offline is tried again.
    _load();
  }

  void _load() {
    if (_canRequestAds && !save.fullVersion) platform.loadInterstitial();
  }

  void _dropForFullVersion() {
    if (!save.fullVersion) return;
    save.removeListener(_dropForFullVersion);
    platform.dropInterstitial();
  }
}
