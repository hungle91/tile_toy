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
  late List<Uri> opened;

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    bool opens = true,
  }) async {
    opened = [];
    late SaveService save;
    await tester.runAsync(() async {
      save = await FileSaveService.load(FakeFileStore());
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: SettingsScreen(
            save: save,
            ads: AdsService(platform: FakeAdPlatform(), save: save),
            openLink: (uri) async {
              opened.add(uri);
              return opens;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapRow(WidgetTester tester, String title) async {
    await tester.scrollUntilVisible(find.text(title), 100);
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
  }

  testWidgets('the two rows open the pages in the app language', (
    tester,
  ) async {
    await pump(tester);
    await tapRow(tester, 'Privacy Policy');
    await tapRow(tester, 'Terms of Use');
    expect(opened, [
      Uri.parse('https://tiletoy.xocami.com/privacy/?language=en'),
      Uri.parse('https://tiletoy.xocami.com/terms/?language=en'),
    ]);
  });

  testWidgets('in Vietnamese they ask for the Vietnamese pages', (
    tester,
  ) async {
    await pump(tester, locale: const Locale('vi'));
    await tapRow(tester, 'Chính sách quyền riêng tư');
    await tapRow(tester, 'Điều khoản sử dụng');
    expect(opened, [
      Uri.parse('https://tiletoy.xocami.com/privacy/?language=vi'),
      Uri.parse('https://tiletoy.xocami.com/terms/?language=vi'),
    ]);
  });

  test('the language carries region and script, which the site maps', () {
    expect(
      legalPageUrl('privacy', const Locale('zh', 'TW')),
      Uri.parse('https://tiletoy.xocami.com/privacy/?language=zh-TW'),
    );
  });

  testWidgets('a link that cannot open shows a message', (tester) async {
    await pump(tester, opens: false);
    await tapRow(tester, 'Privacy Policy');
    expect(find.text('Could not open the page.'), findsOneWidget);
  });
}
