import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tile_toy/features/settings/credits_screen.dart';
import 'package:tile_toy/l10n/app_localizations.dart';

void main() {
  testWidgets('Credits shows the Tile Toy logo and the credits text', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: CreditsScreen(),
      ),
    );

    final logo = tester.widget<Image>(find.byType(Image));
    expect(
      (logo.image as AssetImage).assetName,
      'assets/images/logo_tile_toy.png',
    );
    expect(find.textContaining('Asset House'), findsOneWidget);
    expect(find.textContaining('Freesound'), findsOneWidget);
  });
}
