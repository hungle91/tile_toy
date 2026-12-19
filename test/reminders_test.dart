import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tile_toy/app/theme/theme.dart';
import 'package:tile_toy/core/monetization/ads_service.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/core/reminders/reminders.dart';
import 'package:tile_toy/features/game/results_screen.dart';
import 'package:tile_toy/features/settings/settings_screen.dart';
import 'package:tile_toy/l10n/app_localizations.dart';

import 'fake_ad_platform.dart';
import 'fake_file_store.dart';
import 'fake_reminder_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A Saturday.
  var today = DateTime(2026, 12, 19, 9);
  late FakeFileStore files;
  late FileSaveService save;
  late FakeReminderService service;
  late Reminders reminders;

  Future<void> load() async {
    save = await FileSaveService.load(files, now: () => today);
    reminders = Reminders(save: save, service: service, now: () => today);
    addTearDown(reminders.dispose);
  }

  setUp(() async {
    today = DateTime(2026, 12, 19, 9);
    files = FakeFileStore();
    service = FakeReminderService();
    await load();
  });

  Future<void> solveDaily(String date) =>
      save.recordDaily(date, moves: 30, time: const Duration(seconds: 50));

  group('scheduling', () {
    test('nothing is scheduled until the player turns Reminders on', () async {
      reminders.start();
      await reminders.sync();

      expect(save.settings.reminders, isFalse);
      expect(service.scheduled, isEmpty);
      expect(service.requests, 0);
    });

    test('turning Reminders on schedules the days away from today', () async {
      reminders.start();

      expect(await reminders.turnOn(), isTrue);
      await reminders.sync();

      expect(save.settings.reminders, isTrue);
      expect(service.channel, 'Reminders');
      expect(service.scheduled, [
        (
          at: DateTime(2026, 12, 22, 18, 30),
          title: 'Tile Toy',
          body: 'A new Daily Puzzle is ready.',
        ),
        (
          at: DateTime(2026, 12, 26, 18, 30),
          title: 'Tile Toy',
          body: 'A new Daily Puzzle is ready.',
        ),
        (
          at: DateTime(2027, 1, 2, 18, 30),
          title: 'Tile Toy',
          body: 'A new Daily Puzzle is ready.',
        ),
      ]);
    });

    test('a refused permission leaves Reminders off', () async {
      service.grants = false;
      reminders.start();

      expect(await reminders.turnOn(), isFalse);
      await reminders.sync();

      expect(save.settings.reminders, isFalse);
      expect(service.scheduled, isEmpty);
    });

    test('a solved Daily Puzzle schedules again, with the Streak', () async {
      await solveDaily('2026-12-18');
      reminders.start();
      await reminders.turnOn();
      await reminders.sync();
      expect(service.scheduled, hasLength(3));

      await solveDaily('2026-12-19');
      await reminders.sync();

      expect(service.scheduled.first, (
        at: DateTime(2026, 12, 20, 18, 30),
        title: 'Tile Toy',
        body:
            "Your 2-day Streak ends tonight. Solve today's Daily Puzzle to "
            'keep it.',
      ));
    });

    test('a return visit schedules from the new day', () async {
      reminders.start();
      await reminders.turnOn();
      await reminders.sync();

      today = DateTime(2026, 12, 30, 8);
      await reminders.sync();

      expect(service.scheduled.first.at, DateTime(2027, 1, 2, 18, 30));
    });

    test('turning Reminders off cancels everything scheduled', () async {
      reminders.start();
      await reminders.turnOn();
      await reminders.sync();

      await reminders.turnOff();
      await reminders.sync();

      expect(service.scheduled, isEmpty);
    });

    test('permission taken away in the system turns the setting off', () async {
      reminders.start();
      await reminders.turnOn();
      await reminders.sync();

      service.isAllowed = false;
      await reminders.sync();

      expect(save.settings.reminders, isFalse);
      expect(service.scheduled, isEmpty);
    });

    test(
      'a Streak freeze gained moves the day the Streak is at risk',
      () async {
        await solveDaily('2026-12-18');
        await solveDaily('2026-12-19');
        reminders.start();
        await reminders.turnOn();
        await reminders.sync();
        expect(service.scheduled.first.at, DateTime(2026, 12, 20, 18, 30));

        await save.grantStreakFreeze();
        await reminders.sync();

        // Sunday is covered by the freeze, Monday by the one it adds.
        expect(service.scheduled.first, (
          at: DateTime(2026, 12, 22, 18, 30),
          title: 'Tile Toy',
          body:
              "Your 4-day Streak ends tonight. Solve today's Daily Puzzle to "
              'keep it.',
        ));
      },
    );

    test('a failed run does not stop the next one', () async {
      final reported = <Object>[];
      final onError = FlutterError.onError;
      FlutterError.onError = (details) => reported.add(details.exception);
      addTearDown(() => FlutterError.onError = onError);
      service.failsOnce = true;
      reminders.start();
      await reminders.sync();
      expect(reported, hasLength(1));

      await reminders.turnOn();
      await reminders.sync();

      expect(service.scheduled, hasLength(3));
    });

    test('Reminders speak the language of the app', () async {
      await save.saveSettings(save.settings.copyWith(language: 'vi'));
      reminders.start();
      await reminders.turnOn();
      await reminders.sync();

      expect(service.channel, 'Nhắc nhở');
      expect(service.scheduled.first.body, 'Câu đố hôm nay đã sẵn sàng.');
    });

    test('the choice survives a restart', () async {
      await reminders.turnOn();
      await load();

      expect(save.settings.reminders, isTrue);
      expect(reminders.shouldOffer, isFalse);
    });
  });

  group('the offer after a Daily Puzzle', () {
    Future<void> openResults(WidgetTester tester, {String? dailyDate}) async {
      final picture = (await tester.runAsync(
        () => createTestImage(width: 30, height: 30),
      ))!;
      final result = GameResult(
        size: 3,
        moves: 42,
        elapsed: const Duration(seconds: 75),
        image: picture,
        dailyDate: dailyDate,
      );
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const Text('Home page')),
          GoRoute(
            path: '/results',
            builder: (_, _) => ResultsScreen(
              result: result,
              shareImage: (_, _) async {},
              ads: AdsService(platform: FakeAdPlatform(), save: save),
              reminders: reminders,
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp.router(
          theme: buildAppTheme(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          routerConfig: router,
        ),
      );
      router.push('/results');
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, String label) async {
      await tester.tap(find.text(label));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
    }

    testWidgets('accepting asks the system and turns Reminders on', (
      tester,
    ) async {
      await openResults(tester, dailyDate: '2026-12-19');
      expect(find.text('Turn on reminders?'), findsOneWidget);
      expect(service.requests, 0);

      await tap(tester, 'Turn on');

      expect(service.requests, 1);
      expect(save.settings.reminders, isTrue);
      expect(find.text('Turn on reminders?'), findsNothing);
    });

    testWidgets('"Not now" is final: the app does not offer again', (
      tester,
    ) async {
      await openResults(tester, dailyDate: '2026-12-19');
      await tap(tester, 'Not now');
      expect(service.requests, 0);
      expect(save.settings.reminders, isFalse);

      await tester.pumpWidget(const SizedBox());
      await openResults(tester, dailyDate: '2026-12-20');

      expect(find.text('Turn on reminders?'), findsNothing);
    });

    testWidgets('a refusal by the system says where to allow it', (
      tester,
    ) async {
      service.grants = false;
      await openResults(tester, dailyDate: '2026-12-19');

      await tap(tester, 'Turn on');

      expect(save.settings.reminders, isFalse);
      expect(
        find.text(
          'Allow notifications for Tile Toy in your device settings first.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('no offer after a Game that is not a Daily Puzzle', (
      tester,
    ) async {
      await openResults(tester);

      expect(find.text('Turn on reminders?'), findsNothing);
    });
  });

  group('the Settings switch', () {
    Future<void> pumpSettings(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(
            body: SettingsScreen(
              save: save,
              ads: AdsService(platform: FakeAdPlatform(), save: save),
              reminders: reminders,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> flip(WidgetTester tester) async {
      await tester.tap(find.text('Reminders'));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
    }

    bool isOn(WidgetTester tester) => tester
        .widget<SwitchListTile>(
          find.widgetWithText(SwitchListTile, 'Reminders'),
        )
        .value;

    testWidgets('is off at first and turns Reminders on and off', (
      tester,
    ) async {
      await pumpSettings(tester);
      expect(isOn(tester), isFalse);

      await flip(tester);
      expect(isOn(tester), isTrue);
      expect(service.requests, 1);
      expect(reminders.shouldOffer, isFalse);

      await flip(tester);
      expect(isOn(tester), isFalse);
    });

    testWidgets('stays off when the system refuses', (tester) async {
      service.grants = false;
      await pumpSettings(tester);

      await flip(tester);

      expect(isOn(tester), isFalse);
      expect(
        find.text(
          'Allow notifications for Tile Toy in your device settings first.',
        ),
        findsOneWidget,
      );
    });
  });
}
