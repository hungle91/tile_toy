import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import 'analytics_event.dart';
import 'analytics_service.dart';

/// Firebase Analytics and Crashlytics, both off until consent. The manifest
/// starts them disabled, so nothing is collected before [setConsent] runs.
/// Wrap it in [ConsentGatedAnalytics].
class FirebaseAnalyticsService implements AnalyticsService {
  final _analytics = FirebaseAnalytics.instance;
  final _crashlytics = FirebaseCrashlytics.instance;

  /// Starts Firebase and, in a release build, reports every uncaught error.
  /// Null when Firebase does not start, for example without its config file.
  static Future<FirebaseAnalyticsService?> start() async {
    try {
      await Firebase.initializeApp();
    } on Exception catch (error) {
      debugPrint('Firebase did not start: $error');
      return null;
    }
    final service = FirebaseAnalyticsService();
    if (kReleaseMode) {
      final printError = FlutterError.onError;
      FlutterError.onError = (details) {
        printError?.call(details);
        service._crashlytics.recordFlutterFatalError(details);
      };
      PlatformDispatcher.instance.onError = (error, stack) {
        service._crashlytics.recordError(error, stack, fatal: true);
        return true;
      };
    }
    return service;
  }

  @override
  void log(AnalyticsEvent event) {
    unawaited(
      _analytics
          .logEvent(name: event.name, parameters: event.params)
          .catchError((Object error) => debugPrint('Analytics failed: $error')),
    );
  }

  /// Analytics is the only Firebase use of the player's data here, so the
  /// ad consents stay denied. Crash reports stop at the next launch, and
  /// only a release build sends them.
  @override
  Future<void> setConsent(bool granted) async {
    try {
      await _analytics.setConsent(
        analyticsStorageConsentGranted: granted,
        adStorageConsentGranted: false,
        adUserDataConsentGranted: false,
        adPersonalizationSignalsConsentGranted: false,
      );
      await _analytics.setAnalyticsCollectionEnabled(granted);
      await _crashlytics.setCrashlyticsCollectionEnabled(
        granted && kReleaseMode,
      );
    } on Exception catch (error) {
      debugPrint('Analytics consent failed: $error');
    }
  }
}
