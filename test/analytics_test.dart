import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/core/analytics/analytics_event.dart';
import 'package:tile_toy/core/analytics/analytics_mode.dart';
import 'package:tile_toy/core/analytics/analytics_service.dart';
import 'package:tile_toy/core/progress/save_service.dart';

import 'fake_analytics_service.dart';

void main() {
  group('events carry the parameters of the spec table', () {
    test('level events leave out the Level outside Journey', () {
      final start = AnalyticsEvent.levelStart(mode: 'daily', size: 4);
      expect(start.name, 'level_start');
      expect(start.params, {'mode': 'daily', 'size': 4});
      expect(
        AnalyticsEvent.levelStart(
          mode: 'journey',
          size: 3,
          levelId: '1-2',
        ).params,
        {'mode': 'journey', 'size': 3, 'level_id': '1-2'},
      );
    });

    test('level_complete', () {
      expect(
        AnalyticsEvent.levelComplete(
          mode: 'journey',
          size: 3,
          levelId: '1-2',
          moves: 20,
          timeS: 31,
          stars: 2,
          hintsUsed: 1,
          undos: 3,
        ).params,
        {
          'mode': 'journey',
          'size': 3,
          'level_id': '1-2',
          'moves': 20,
          'time_s': 31,
          'stars': 2,
          'hints_used': 1,
          'undos': 3,
        },
      );
      expect(
        AnalyticsEvent.levelComplete(
          mode: 'quick_play',
          size: 3,
          moves: 1,
          timeS: 1,
          hintsUsed: 0,
          undos: 0,
        ).params.keys,
        isNot(containsAll(['level_id', 'stars'])),
      );
    });

    test('the other events', () {
      expect(
        AnalyticsEvent.levelQuit(
          mode: 'quick_play',
          size: 5,
          moves: 9,
          timeS: 12,
        ).params,
        {'mode': 'quick_play', 'size': 5, 'moves': 9, 'time_s': 12},
      );
      expect(
        AnalyticsEvent.hintUsed(
          mode: 'journey',
          size: 4,
          source: 'free',
        ).params,
        {'mode': 'journey', 'size': 4, 'source': 'free'},
      );
      expect(
        AnalyticsEvent.dailyComplete(
          date: '2026-12-01',
          size: 4,
          moves: 30,
          timeS: 90,
          streak: 5,
        ).params,
        {
          'date': '2026-12-01',
          'size': 4,
          'moves': 30,
          'time_s': 90,
          'streak': 5,
        },
      );
      expect(AnalyticsEvent.streakLost(streakLength: 7).params, {
        'streak_length': 7,
      });
      expect(AnalyticsEvent.photoImport(size: 4, source: 'camera').params, {
        'size': 4,
        'source': 'camera',
      });
      expect(AnalyticsEvent.shareResult(mode: 'daily', size: 3).params, {
        'mode': 'daily',
        'size': 3,
      });
      expect(AnalyticsEvent.shellChange(color: 'yellow').params, {
        'color': 'yellow',
      });
      expect(
        AnalyticsEvent.adShown(type: 'rewarded', placement: 'hints').params,
        {'type': 'rewarded', 'placement': 'hints'},
      );
      expect(AnalyticsEvent.iapPurchase(productId: 'full_version').params, {
        'product_id': 'full_version',
      });
      expect(AnalyticsEvent.tutorialComplete(durationS: 40).params, {
        'duration_s': 40,
      });
    });

    test('Modes have snake_case names', () {
      expect(
        [for (final mode in Mode.values) mode.analyticsName],
        ['quick_play', 'journey', 'daily', 'my_photos'],
      );
    });
  });

  group('consent', () {
    late FakeAnalyticsService inner;
    late ConsentGatedAnalytics gated;
    final event = AnalyticsEvent.shellChange(color: 'yellow');

    setUp(() {
      inner = FakeAnalyticsService();
      gated = ConsentGatedAnalytics(inner);
    });

    test('nothing passes before consent', () {
      gated.log(event);
      expect(inner.events, isEmpty);
    });

    test(
      'events pass while consent is granted, and stop when it is not',
      () async {
        await gated.setConsent(true);
        gated.log(event);
        expect(inner.events, hasLength(1));
        await gated.setConsent(false);
        gated.log(event);
        expect(inner.events, hasLength(1));
        expect(inner.consents, [true, false]);
      },
    );

    test('an event from before consent is dropped, not kept', () async {
      gated.log(event);
      await gated.setConsent(true);
      expect(inner.events, isEmpty);
    });

    test('followConsent applies the current value and every change', () {
      final consent = ValueNotifier(false);
      followConsent(inner, consent);
      consent.value = true;
      consent.value = false;
      expect(inner.consents, [false, true, false]);
    });
  });
}
