import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/app/app.dart';
import 'package:tile_toy/app/router.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/core/widgets/app_tab_bar.dart';

import 'fake_feedback.dart';
import 'fake_file_store.dart';
import 'fake_images.dart';
import 'fake_photo_store.dart';
import 'fake_ad_platform.dart';
import 'fake_store.dart';
import 'fake_legal_loader.dart';

void main() {
  setUpAll(() async {
    // Real glyph widths: the test font would hide a label that is too long.
    final baloo = FontLoader('Baloo 2');
    for (final weight in ['Medium', 'SemiBold', 'Bold']) {
      baloo.addFont(rootBundle.load('assets/fonts/Baloo2-$weight.ttf'));
    }
    await baloo.load();
  });

  for (final locale in ['en', 'vi']) {
    testWidgets('tab labels are not cut off on a 360 px phone ($locale)', (
      tester,
    ) async {
      tester.platformDispatcher.localesTestValue = [Locale(locale)];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final save = await FileSaveService.load(FakeFileStore());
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
          ),
        ),
      );
      await tester.pumpAndSettle();

      final labels = find.descendant(
        of: find.byType(AppTabBar),
        matching: find.byType(Text),
      );
      expect(labels, findsNWidgets(5));

      // The selected tile has the thicker border, so select each tab in turn.
      for (var selected = 0; selected < 5; selected++) {
        await tester.tap(labels.at(selected));
        await tester.pumpAndSettle();
        for (var i = 0; i < 5; i++) {
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(of: labels.at(i), matching: find.byType(RichText)),
          );
          expect(
            paragraph.didExceedMaxLines,
            isFalse,
            reason: '"${paragraph.text.toPlainText()}" is cut off',
          );
        }
      }
    });
  }
}
