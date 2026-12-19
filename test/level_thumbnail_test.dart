import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tile_toy/app/theme/theme.dart';
import 'package:tile_toy/app/theme/tokens.dart';
import 'package:tile_toy/core/widgets/art_icon.dart';
import 'package:tile_toy/core/widgets/star_row.dart';
import 'package:tile_toy/features/journey/journey_screen.dart';
import 'package:tile_toy/l10n/app_localizations.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: SizedBox(width: 120, height: 160, child: child)),
    ),
  );

  BoxDecoration thumbFrame(WidgetTester tester) => tester
      .widgetList<DecoratedBox>(
        find.descendant(
          of: find.byType(LevelTile),
          matching: find.byType(DecoratedBox),
        ),
      )
      .map((box) => box.decoration)
      .whereType<BoxDecoration>()
      .singleWhere((d) => d.boxShadow == AppShadow.thumb);

  group('LevelTile', () {
    for (final locked in [false, true]) {
      testWidgets('frames the thumbnail with a shadow, locked: $locked', (
        tester,
      ) async {
        await pump(
          tester,
          LevelTile(number: 3, stars: 2, locked: locked, onPressed: () {}),
        );

        final frame = thumbFrame(tester);
        expect(frame.color, ToyTokens.levelFrame);
        expect(
          tester
              .widget<Padding>(
                find.descendant(
                  of: find.byType(LevelTile),
                  matching: find.byWidgetPredicate(
                    (w) =>
                        w is Padding &&
                        w.padding ==
                            const EdgeInsets.all(ToyTokens.levelFrameWidth),
                  ),
                ),
              )
              .padding,
          const EdgeInsets.all(ToyTokens.levelFrameWidth),
        );
        expect(frame.borderRadius, BorderRadius.circular(AppRadius.thumb));
      });
    }

    testWidgets('a locked Level stays dimmed and shows the lock', (
      tester,
    ) async {
      await pump(
        tester,
        LevelTile(number: 3, stars: 0, locked: true, onPressed: () {}),
      );

      final dim = tester.widget<Opacity>(
        find.descendant(
          of: find.byType(LevelTile),
          matching: find.byType(Opacity),
        ),
      );
      expect(dim.opacity, ToyTokens.levelLockedOpacity);
      expect(
        find.byWidgetPredicate((w) => w is ArtIcon && w.art == Art.lock),
        findsOneWidget,
      );
    });
  });

  testWidgets('StarRow puts a shadow under each of the three stars', (
    tester,
  ) async {
    await pump(tester, const StarRow(stars: 1, label: 'one star'));

    expect(find.byType(ImageFiltered), findsNWidgets(3));
  });
}
