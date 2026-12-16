import 'package:flutter/foundation.dart';

import 'analytics_event.dart';

/// Analytics and crash reports as the app uses them. Nothing is collected
/// until [setConsent] says the player's consent allows it.
abstract interface class AnalyticsService {
  void log(AnalyticsEvent event);

  /// Turns collection on or off. Crash reports stop from the next launch.
  Future<void> setConsent(bool granted);
}

/// Collects nothing, for tests and for builds where Firebase did not start.
class NoopAnalyticsService implements AnalyticsService {
  const NoopAnalyticsService();

  @override
  void log(AnalyticsEvent event) {}

  @override
  Future<void> setConsent(bool granted) async {}
}

/// Passes events to [inner] only while consent is granted. Events from
/// before then are dropped, not kept.
class ConsentGatedAnalytics implements AnalyticsService {
  ConsentGatedAnalytics(this.inner);

  final AnalyticsService inner;
  bool _granted = false;

  @override
  void log(AnalyticsEvent event) {
    if (_granted) inner.log(event);
  }

  @override
  Future<void> setConsent(bool granted) {
    _granted = granted;
    return inner.setConsent(granted);
  }
}

/// Follows [consent] with [analytics]: now, and at every change. Consent
/// starts out false.
void followConsent(AnalyticsService analytics, ValueListenable<bool> consent) {
  void apply() => analytics.setConsent(consent.value);
  consent.addListener(apply);
  apply();
}
