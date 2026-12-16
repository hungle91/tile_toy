import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tile_toy/app/theme/theme.dart';
import 'package:tile_toy/core/monetization/ads_service.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/features/game/results_screen.dart';
import 'package:tile_toy/l10n/app_localizations.dart';

import 'fake_ad_platform.dart';
import 'fake_file_store.dart';

void main() {
  late FakeAdPlatform platform;
  late AdsService ads;
  var shares = 0;

  setUp(() async {
    shares = 0;
    platform = FakeAdPlatform();
    final save = await FileSaveService.load(
      FakeFileStore(),
      now: () => DateTime(2026),
    );
    ads = AdsService(platform: platform, save: save);
    await ads.start();
  });

  /// Opens Results over a Home page, after [solvedBefore] solved Games.
  Future<void> openResults(
    WidgetTester tester, {
    int solvedBefore = 3,
    bool firstGame = false,
  }) async {
    for (var n = 0; n < solvedBefore; n++) {
      ads.gameSolved();
    }
    final picture = (await tester.runAsync(
      () => createTestImage(width: 30, height: 30),
    ))!;
    final result = GameResult(
      size: 3,
      moves: 42,
      elapsed: const Duration(seconds: 75),
      image: picture,
      firstGame: firstGame,
    );
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Text('Home page')),
        GoRoute(
          path: '/results',
          builder: (_, _) => ResultsScreen(
            result: result,
            shareImage: (_, _) async => shares++,
            ads: ads,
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

  testWidgets('leaving the 4th Results waits for the interstitial to '
      'close', (tester) async {
    platform.closing = Completer();
    await openResults(tester);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(platform.shown, 1);
    expect(find.text('Home page'), findsNothing);

    platform.closing!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Home page'), findsOneWidget);
  });

  testWidgets('Share shows no interstitial', (tester) async {
    await openResults(tester);
    await tester.runAsync(() async {
      await tester.tap(find.text('Share'));
      for (var i = 0; i < 200 && shares == 0; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
    expect(shares, 1);
    expect(platform.shown, 0);
  });

  testWidgets('the back gesture shows the interstitial, then goes back', (
    tester,
  ) async {
    await openResults(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(platform.shown, 1);
    expect(find.text('Home page'), findsOneWidget);
  });

  testWidgets('with no interstitial due, back leaves at once', (tester) async {
    await openResults(tester, solvedBefore: 0);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(platform.shown, 0);
    expect(find.text('Home page'), findsOneWidget);
  });

  testWidgets('the First Game is not counted', (tester) async {
    await openResults(tester, firstGame: true);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(platform.shown, 0);
    expect(find.text('Home page'), findsOneWidget);
  });
}
