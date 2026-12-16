import 'package:flutter/widgets.dart';

import '../progress/save_service.dart';
import 'ad_pacing.dart';
import 'ad_platform.dart';

/// Consent and interstitials, by the rules in the spec's Monetization
/// section. It lives as long as the app.
class AdsService {
  AdsService({
    required this.platform,
    required this.save,
    DateTime Function() now = DateTime.now,
  }) : _now = now,
       _session = AdSession(now: now);

  final AdPlatform platform;
  final SaveService save;
  final DateTime Function() _now;
  final AdSession _session;
  AppLifecycleListener? _lifecycle;
  bool _canRequestAds = false;

  /// Whether Settings offers the consent form again.
  final privacyOptionsRequired = ValueNotifier(false);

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
      privacyOptionsRequired.value = await platform.privacyOptionsRequired();
    } on Exception catch (error) {
      debugPrint('Consent failed: $error');
    }
    _load();
  }

  Future<void> showPrivacyOptions() => platform.showPrivacyOptions();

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
      if (await platform.showInterstitial()) _session.interstitialShown();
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
