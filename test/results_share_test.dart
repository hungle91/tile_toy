import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tile_toy/app/theme/theme.dart';
import 'package:tile_toy/app/theme/tokens.dart';
import 'package:tile_toy/core/monetization/ads_service.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/core/widgets/star_row.dart';
import 'package:tile_toy/features/game/results_screen.dart';
import 'package:tile_toy/features/share/share_card.dart';
import 'package:tile_toy/features/shell/shell_color.dart';
import 'package:tile_toy/features/shell/toy_shell.dart';
import 'package:tile_toy/l10n/app_localizations.dart';

import 'fake_ad_platform.dart';
import 'fake_analytics_service.dart';
import 'fake_file_store.dart';

void main() {
  late ui.Image picture;
  late AdsService ads;

  setUp(() async => ads = fakeAds(await FileSaveService.load(FakeFileStore())));

  Future<GameResult> result(
    WidgetTester tester, {
    String? dailyDate,
    int? stars,
    bool firstGame = false,
    Mode? mode,
  }) async {
    picture = (await tester.runAsync(
      () => createTestImage(width: 30, height: 30),
    ))!;
    return GameResult(
      mode: mode,
      size: 3,
      moves: 42,
      elapsed: const Duration(seconds: 75),
      image: picture,
      dailyDate: dailyDate,
      stars: stars,
      firstGame: firstGame,
    );
  }

  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: home,
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Taps Share and lets the image be made, which needs real async work.
  Future<void> tapShare(WidgetTester tester, bool Function() done) async {
    await tester.ensureVisible(find.text('Share'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Share'));
      for (var i = 0; i < 200 && !done(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
    expect(done(), isTrue);
  }

  testWidgets('Share logs share_result once the sheet is opened', (
    tester,
  ) async {
    final analytics = FakeAnalyticsService();
    var calls = 0;
    await pump(
      tester,
      ResultsScreen(
        result: await result(tester, mode: Mode.daily, dailyDate: '2026-12-01'),
        shareImage: (png, origin) async => calls++,
        ads: ads,
        analytics: analytics,
      ),
    );
    expect(analytics.events, isEmpty);
    await tapShare(tester, () => calls > 0);
    await tester.pumpAndSettle();
    expect(analytics.last('share_result').params, {'mode': 'daily', 'size': 3});
  });

  testWidgets('a share that fails logs nothing', (tester) async {
    final analytics = FakeAnalyticsService();
    var calls = 0;
    await pump(
      tester,
      ResultsScreen(
        result: await result(tester, mode: Mode.quickPlay),
        shareImage: (png, origin) async {
          calls++;
          throw Exception('no sheet');
        },
        ads: ads,
        analytics: analytics,
      ),
    );
    await tapShare(tester, () => calls > 0);
    await tester.pumpAndSettle();
    expect(analytics.events, isEmpty);
  });

  testWidgets('Share offers a 1080x1350 PNG of the toy', (tester) async {
    Uint8List? sent;
    Rect? from;
    await pump(
      tester,
      ResultsScreen(
        result: await result(tester),
        shareImage: (png, origin) async => (sent, from) = (png, origin),
        ads: ads,
      ),
    );

    await tapShare(tester, () => sent != null);
    await tester.pumpAndSettle();

    final image = (await tester.runAsync(() => decodeImageFromList(sent!)))!;
    expect((image.width, image.height), (1080, 1350));
    // The logo had loaded: its middle is not the bare page.
    final pixels = (await tester.runAsync(() => image.toByteData()))!;
    final middle = (192 * image.width + image.width ~/ 2) * 4;
    expect(
      pixels.getUint32(middle),
      isNot(AppColors.page.toARGB32() << 8 & 0xFFFFFFFF | 0xFF),
    );
    expect(from!.isEmpty, isFalse);
    // The image was made off screen and is gone again.
    expect(find.byType(ShareCard), findsNothing);
  });

  testWidgets('Share is locked while the sheet is open', (tester) async {
    var calls = 0;
    final sheet = Completer<void>();
    await pump(
      tester,
      ResultsScreen(
        result: await result(tester),
        shareImage: (_, _) {
          calls++;
          return sheet.future;
        },
        ads: ads,
      ),
    );

    await tapShare(tester, () => calls > 0);
    await tester.tap(find.text('Share'));
    await tester.pump();
    expect(calls, 1);

    sheet.complete();
    await tester.pumpAndSettle();
    await tapShare(tester, () => calls > 1);
  });

  testWidgets('a failed share says so', (tester) async {
    var failed = false;
    Future<void> failing(Uint8List png, Rect origin) async {
      failed = true;
      throw StateError('no sheet');
    }

    await pump(
      tester,
      ResultsScreen(
        result: await result(tester),
        shareImage: failing,
        ads: ads,
      ),
    );

    await tapShare(tester, () => failed);
    await tester.pumpAndSettle();

    expect(find.text('Could not share the image.'), findsOneWidget);
  });

  testWidgets('the First Game has no Share', (tester) async {
    await pump(
      tester,
      ResultsScreen(
        result: await result(tester, firstGame: true),
        shareImage: (_, _) async {},
        ads: ads,
      ),
    );

    expect(find.text('Share'), findsNothing);
  });

  Future<void> pumpCard(WidgetTester tester, GameResult result) => pump(
    tester,
    Center(
      child: SizedBox.fromSize(
        size: ShareCard.size,
        child: ShareCard(result: result, shellColor: ShellColor.pink),
      ),
    ),
  );

  testWidgets('the image shows the shell color, time and Moves', (
    tester,
  ) async {
    await pumpCard(tester, await result(tester));

    expect(
      tester.widget<ToyShell>(find.byType(ToyShell)).color,
      ShellColor.pink,
    );
    expect(find.text('Moves'), findsOneWidget);
    expect(find.text('Time'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.text('1:15'), findsOneWidget);
    expect(find.byType(StarRow), findsNothing);
  });

  testWidgets('a Journey image shows the stars', (tester) async {
    await pumpCard(tester, await result(tester, stars: 2));

    expect(tester.widget<StarRow>(find.byType(StarRow)).stars, 2);
  });

  testWidgets('a Daily Puzzle image shows its date', (tester) async {
    await pumpCard(tester, await result(tester, dailyDate: '2026-12-13'));

    expect(find.text('Dec 13, 2026'), findsOneWidget);
  });
}
