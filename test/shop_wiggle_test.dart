import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tile_toy/app/theme/theme.dart';
import 'package:tile_toy/app/theme/tokens.dart';
import 'package:tile_toy/core/monetization/ads_service.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/features/home/home_screen.dart';
import 'package:tile_toy/l10n/app_localizations.dart';

import 'fake_ad_platform.dart';
import 'fake_file_store.dart';
import 'fake_photo_store.dart';

void main() {
  late SaveService save;
  late AdsService ads;

  setUp(() async {
    save = await FileSaveService.load(FakeFileStore());
    ads = fakeAds(save);
  });

  Future<void> openHome(
    WidgetTester tester, {
    bool reduceMotion = false,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 844),
          disableAnimations: reduceMotion,
        ),
        child: MaterialApp(
          theme: buildAppTheme(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: HomeScreen(
              key: UniqueKey(),
              picture: Completer<ui.Image>().future,
              photoStore: FakePhotoStore(),
              save: save,
              ads: ads,
              now: DateTime.now,
            ),
          ),
        ),
      ),
    );
  }

  double shopTurns(WidgetTester tester) => tester
      .widget<RotationTransition>(
        find
            .ancestor(
              of: find.byTooltip('Shop'),
              matching: find.byType(RotationTransition),
            )
            .first,
      )
      .turns
      .value;

  testWidgets('wiggles once when Home opens, then rests', (tester) async {
    await openHome(tester);
    await tester.pump();
    await tester.pump(AppMotion.wiggle ~/ 8);
    expect(shopTurns(tester), isNot(0));

    await tester.pump(AppMotion.wiggle);
    expect(shopTurns(tester), 0);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('wiggles again only in a new Session', (tester) async {
    await openHome(tester);
    await tester.pumpAndSettle();

    await openHome(tester);
    await tester.pump();
    await tester.pump(AppMotion.wiggle ~/ 8);
    expect(shopTurns(tester), 0);
  });

  testWidgets('stays still for the Full Version', (tester) async {
    await tester.runAsync(save.grantFullVersion);
    await openHome(tester);
    await tester.pump();
    await tester.pump(AppMotion.wiggle ~/ 8);
    expect(shopTurns(tester), 0);
  });

  testWidgets('stays still when the device asks for reduced motion', (
    tester,
  ) async {
    await openHome(tester, reduceMotion: true);
    await tester.pump();
    await tester.pump(AppMotion.wiggle ~/ 8);
    expect(shopTurns(tester), 0);
  });
}
