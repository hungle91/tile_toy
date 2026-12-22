import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tile_toy/app/app.dart';
import 'package:tile_toy/app/router.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/features/daily/daily_calendar.dart';

import 'fake_feedback.dart';
import 'fake_file_store.dart';
import 'fake_images.dart';
import 'fake_photo_store.dart';
import 'fake_ad_platform.dart';
import 'fake_store.dart';
import 'fake_legal_loader.dart';

void main() {
  // Solved on Nov 20, Dec 10 and Dec 13. The Streak reset after Nov 20, so
  // Dec 9 was plain missed; freezes covered Dec 11, 12 and 14. Today is
  // Tuesday Dec 15, not yet solved.
  Future<FakeFileStore> playedFiles() async {
    final files = FakeFileStore();
    Future<void> solveOn(DateTime day) async {
      final save = await FileSaveService.load(files, now: () => day);
      await save.recordDaily(
        day.toIso8601String().substring(0, 10),
        moves: 80,
        time: const Duration(seconds: 90),
      );
    }

    await solveOn(DateTime(2026, 11, 20, 9));
    await solveOn(DateTime(2026, 12, 10, 9));
    await solveOn(DateTime(2026, 12, 13, 9));
    return files;
  }

  final today = DateTime(2026, 12, 15, 9);

  Future<void> openDaily(
    WidgetTester tester,
    FakeFileStore files, {
    Size size = const Size(390, 844),
    String locale = 'en',
  }) async {
    tester.platformDispatcher.localesTestValue = [Locale(locale)];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final save = await FileSaveService.load(files, now: () => today);
    await save.finishFirstGame();
    await tester.pumpWidget(
      TileToyApp(
        save: save,
        router: buildRouter(
          picture: Completer<ui.Image>().future,
          images: FakeImages(),
          feedback: fakeFeedback(save),
          save: save,
          fullVersion: fakeFullVersion(save),
          ads: fakeAds(save),
          photoStore: FakePhotoStore(),
          legal: offlineLegalLoader(),
          now: () => today,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(locale == 'en' ? 'Daily' : 'Hôm nay').last);
    await tester.pumpAndSettle();
  }

  IconButton arrow(WidgetTester tester, IconData icon) =>
      tester.widget<IconButton>(find.widgetWithIcon(IconButton, icon));

  testWidgets('each day is announced with its state', (tester) async {
    final handle = tester.ensureSemantics();
    await openDaily(tester, await playedFiles());

    for (final label in [
      'Thursday, December 10, 2026, solved',
      'Wednesday, December 9, 2026, missed',
      'Friday, December 11, 2026, covered by a Streak freeze',
      'Sunday, December 13, 2026, solved',
      'Monday, December 14, 2026, covered by a Streak freeze',
      'Tuesday, December 15, 2026, today',
      'Wednesday, December 16, 2026, not yet',
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    handle.dispose();
  });

  testWidgets('days before the first recorded day announce no state', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final files = FakeFileStore();
    final save = await FileSaveService.load(
      files,
      now: () => DateTime(2026, 12, 13, 9),
    );
    await save.recordDaily(
      '2026-12-13',
      moves: 80,
      time: const Duration(seconds: 90),
    );
    await openDaily(tester, files);

    expect(
      find.bySemanticsLabel('Sunday, December 13, 2026, solved'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp(r'December 12, 2026')), findsNothing);
    handle.dispose();
  });

  testWidgets('the labels follow the language', (tester) async {
    final handle = tester.ensureSemantics();
    await openDaily(tester, await playedFiles(), locale: 'vi');

    expect(
      find.bySemanticsLabel(RegExp(r'^.*10.*12.*2026.*, đã giải$')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp(r'^.*15.*12.*2026.*, hôm nay$')),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('the month buttons stop at the first recorded day and today', (
    tester,
  ) async {
    await openDaily(tester, await playedFiles());
    const previous = Icons.chevron_left_rounded;
    const next = Icons.chevron_right_rounded;

    expect(find.text('December 2026'), findsOneWidget);
    expect(arrow(tester, previous).onPressed, isNotNull);
    expect(arrow(tester, next).onPressed, isNull);

    await tester.tap(find.byIcon(previous));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
    expect(arrow(tester, previous).onPressed, isNull);
    expect(arrow(tester, next).onPressed, isNotNull);

    await tester.tap(find.byIcon(next));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
  });

  testWidgets('with nothing recorded the calendar shows only this month', (
    tester,
  ) async {
    await openDaily(tester, FakeFileStore());

    expect(arrow(tester, Icons.chevron_left_rounded).onPressed, isNull);
    expect(arrow(tester, Icons.chevron_right_rounded).onPressed, isNull);
  });

  testWidgets('a tablet in landscape puts the calendar beside Play', (
    tester,
  ) async {
    await openDaily(tester, await playedFiles(), size: const Size(1024, 768));

    expect(tester.takeException(), isNull);
    final play = tester.getCenter(find.text('Play'));
    final calendar = tester.getCenter(find.byType(DailyCalendar));
    expect(calendar.dx, greaterThan(play.dx));
    expect(tester.getRect(find.byType(DailyCalendar)).bottom, lessThan(768));
  });

  testWidgets('the rail at its narrowest still leaves room for two columns', (
    tester,
  ) async {
    await openDaily(tester, await playedFiles(), size: const Size(840, 600));

    expect(tester.takeException(), isNull);
    final play = tester.getCenter(find.text('Play'));
    final calendar = tester.getCenter(find.byType(DailyCalendar));
    expect(calendar.dx, greaterThan(play.dx));
  });

  testWidgets('a tablet in portrait stacks the calendar under Play', (
    tester,
  ) async {
    await openDaily(tester, await playedFiles(), size: const Size(768, 1024));

    expect(tester.takeException(), isNull);
    final play = tester.getCenter(find.text('Play'));
    final calendar = tester.getCenter(find.byType(DailyCalendar));
    expect(calendar.dy, greaterThan(play.dy));
  });

  testWidgets('a narrow phone stacks the calendar under Play', (tester) async {
    await openDaily(tester, await playedFiles(), size: const Size(320, 568));

    expect(tester.takeException(), isNull);
    final play = tester.getCenter(find.text('Play'));
    final calendar = tester.getCenter(find.byType(DailyCalendar));
    expect(calendar.dy, greaterThan(play.dy));
  });
}
