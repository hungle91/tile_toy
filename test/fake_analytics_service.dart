import 'package:tile_toy/core/analytics/analytics_event.dart';
import 'package:tile_toy/core/analytics/analytics_service.dart';

/// Records the events and consent changes it is given.
class FakeAnalyticsService implements AnalyticsService {
  final events = <AnalyticsEvent>[];
  final consents = <bool>[];

  /// The names of the events logged, oldest first.
  List<String> get names => [for (final event in events) event.name];

  AnalyticsEvent last(String name) =>
      events.lastWhere((event) => event.name == name);

  @override
  void log(AnalyticsEvent event) => events.add(event);

  @override
  Future<void> setConsent(bool granted) async => consents.add(granted);
}
