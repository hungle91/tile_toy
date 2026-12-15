import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tile_toy/app/theme/theme.dart';
import 'package:tile_toy/core/monetization/full_version.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/features/shop/shop_screen.dart';
import 'package:tile_toy/l10n/app_localizations.dart';

import 'fake_file_store.dart';
import 'fake_store.dart';

void main() {
  Future<SaveService> pumpShop(WidgetTester tester, FakeStore store) async {
    final save = await FileSaveService.load(FakeFileStore());
    final fullVersion = FullVersion(store: store, save: save, announce: () {});
    addTearDown(fullVersion.dispose);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        theme: buildAppTheme(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ShopScreen(fullVersion: fullVersion)),
      ),
    );
    await tester.pumpAndSettle();
    return save;
  }

  testWidgets('offers the Full Version at the store price, with Restore '
      'Purchases', (tester) async {
    await pumpShop(tester, FakeStore());

    expect(find.text('Full Version'), findsOneWidget);
    expect(find.text('Unlimited Hints'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel(r'Buy · $2.99')),
      matchesSemantics(
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    expect(find.bySemanticsLabel('Restore purchases'), findsOneWidget);
    expect(find.textContaining('not available'), findsNothing);
  });

  testWidgets('without a price, Buy is disabled and says why', (tester) async {
    await pumpShop(tester, FakeStore()..priceText = null);

    expect(
      tester.getSemantics(find.bySemanticsLabel('Buy')),
      matchesSemantics(isButton: true, hasEnabledState: true),
    );
    expect(
      find.text(
        'The store is not available. Check your connection and try again '
        'later.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('once owned, the card says so and offers nothing to '
      'buy', (tester) async {
    final store = FakeStore();
    final save = await pumpShop(tester, store);
    await tester.runAsync(save.grantFullVersion);
    await tester.pumpAndSettle();

    expect(find.text('You have the Full Version.'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Buy')), findsNothing);
    expect(find.bySemanticsLabel('Restore purchases'), findsNothing);
  });
}
