import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/features/shell/shell_color.dart';

import 'fake_analytics_service.dart';
import 'fake_file_store.dart';

void main() {
  late FakeAnalyticsService analytics;
  late FakeFileStore files;

  setUp(() {
    analytics = FakeAnalyticsService();
    files = FakeFileStore();
  });

  Future<FileSaveService> open(DateTime now) =>
      FileSaveService.load(files, now: () => now, analytics: analytics);

  Future<void> solve(SaveService save, DateTime day) =>
      save.recordDaily(dateKey(day), moves: 1, time: Duration.zero);

  group('streak_lost', () {
    // 2026-12-13 is a Sunday.
    test('is logged once, with the length of the Streak that ended', () async {
      var save = await open(DateTime(2026, 12, 13, 9));
      await solve(save, DateTime(2026, 12, 13));
      // Monday is covered by the freeze it brought, then Tuesday is solved.
      save = await open(DateTime(2026, 12, 15, 9));
      await solve(save, DateTime(2026, 12, 15));
      expect(analytics.events, isEmpty);

      // Wednesday is missed with no freeze left.
      save = await open(DateTime(2026, 12, 17, 9));
      await save.markFiveByFiveTipSeen();
      expect(analytics.names, ['streak_lost']);
      expect(analytics.last('streak_lost').params, {'streak_length': 3});

      await save.saveSettings(save.settings.copyWith(tileNumbers: true));
      expect(analytics.names, ['streak_lost']);
    });

    test('is not logged when a freeze covers the missed day', () async {
      var save = await open(DateTime(2026, 12, 13, 9));
      await solve(save, DateTime(2026, 12, 13));
      save = await open(DateTime(2026, 12, 15, 9));
      await save.markFiveByFiveTipSeen();
      expect(save.frozenDates, {'2026-12-14'});
      expect(analytics.events, isEmpty);
    });

    test('is not logged when there was no Streak to lose', () async {
      var save = await open(DateTime(2026, 12, 13, 9));
      save = await open(DateTime(2026, 12, 20, 9));
      await save.markFiveByFiveTipSeen();
      expect(analytics.events, isEmpty);
    });

    test('is logged when a Streak freeze is granted after the loss', () async {
      var save = await open(DateTime(2026, 12, 13, 9));
      await solve(save, DateTime(2026, 12, 13));
      save = await open(DateTime(2026, 12, 17, 9));
      await save.grantStreakFreeze();
      expect(analytics.names, ['streak_lost']);
      expect(analytics.last('streak_lost').params, {'streak_length': 2});
    });
  });

  test('a Hint comes from the allowance, then a reward, or the Full '
      'Version', () async {
    final save = await open(DateTime(2026, 12, 13, 9));
    expect(save.hintSource, HintSource.free);
    await save.useHint();
    await save.useHint();
    expect(save.hintSource, HintSource.free);
    await save.useHint();
    expect(save.hintSource, HintSource.rewarded);
    await save.grantHints();
    expect(save.hintSource, HintSource.rewarded);
    await save.useHint();
    expect(save.hintsLeft, 2);
    await save.grantFullVersion();
    expect(save.hintSource, HintSource.premium);
  });

  group('shell_change', () {
    test('is logged when the color really changes', () async {
      final save = await open(DateTime(2026, 12, 13, 9));
      await save.unlockShell(ShellColor.pink);
      await save.saveSettings(
        save.settings.copyWith(shellColor: ShellColor.pink),
      );
      expect(analytics.last('shell_change').params, {'color': 'pink'});

      await save.saveSettings(
        save.settings.copyWith(shellColor: ShellColor.pink),
      );
      await save.saveSettings(save.settings.copyWith(tileNumbers: true));
      expect(analytics.events, hasLength(1));
    });

    test('is not logged for a color that is still locked', () async {
      final save = await open(DateTime(2026, 12, 13, 9));
      await save.saveSettings(
        save.settings.copyWith(shellColor: ShellColor.pink),
      );
      expect(analytics.events, isEmpty);
    });
  });
}
