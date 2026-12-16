import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tile_toy/app/theme/theme.dart';
import 'package:tile_toy/core/monetization/ads_service.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/features/settings/settings_screen.dart';
import 'package:tile_toy/l10n/app_localizations.dart';

import 'fake_ad_platform.dart';
import 'fake_file_store.dart';

void main() {
  Future<FakeAdPlatform> pump(
    WidgetTester tester, {
    required bool required,
  }) async {
    final platform = FakeAdPlatform()..privacyOptions = required;
    late AdsService ads;
    late SaveService save;
    await tester.runAsync(() async {
      save = await FileSaveService.load(FakeFileStore());
      ads = AdsService(platform: platform, save: save);
      await ads.start();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: SettingsScreen(save: save, ads: ads),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return platform;
  }

  testWidgets('the ad consent entry opens the consent form where it is '
      'required', (tester) async {
    final platform = await pump(tester, required: true);
    await tester.scrollUntilVisible(find.text('Ad privacy choices'), 100);
    await tester.tap(find.text('Ad privacy choices'));
    expect(platform.privacyForms, 1);
  });

  testWidgets('elsewhere there is no ad consent entry', (tester) async {
    await pump(tester, required: false);
    expect(find.text('Ad privacy choices'), findsNothing);
  });
}
