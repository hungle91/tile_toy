import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tile_toy/app/theme/theme.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/core/widgets/art_icon.dart';
import 'package:tile_toy/features/shell/shell_style.dart';
import 'package:tile_toy/features/shell/shell_picker.dart';
import 'package:tile_toy/l10n/app_localizations.dart';

import 'fake_file_store.dart';

void main() {
  Future<SaveService> pumpPicker(
    WidgetTester tester, {
    String locale = 'en',
    Future<void> Function(SaveService save)? before,
  }) async {
    final save = await FileSaveService.load(FakeFileStore());
    await before?.call(save);
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(locale),
        theme: buildAppTheme(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ShellPicker(save: save)),
      ),
    );
    await tester.pumpAndSettle();
    return save;
  }

  testWidgets('shows all six shells with their names', (tester) async {
    await pumpPicker(tester);

    for (final name in [
      'Yellow',
      'Polka dots',
      'Stripes',
      'Checks',
      'Waves',
      'Transparent',
    ]) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
  });

  testWidgets('a locked shell shows its unlock condition', (tester) async {
    await pumpPicker(tester);

    for (final condition in [
      'Earn 30 stars in Journey',
      'Keep a 7-day Streak',
      'Finish Stage 1',
      'Solve 5 different photos of your own',
      'Finish Stage 2 or get the Full Version',
    ]) {
      expect(find.text(condition), findsOneWidget, reason: condition);
    }
    expect(
      find.byWidgetPredicate((w) => w is ArtIcon && w.art == Art.lock),
      findsNWidgets(5),
    );
  });

  testWidgets('an unlocked shell loses its lock and condition', (tester) async {
    await pumpPicker(
      tester,
      before: (save) => save.unlockShell(ShellStyle.dots),
    );

    expect(find.text('Earn 30 stars in Journey'), findsNothing);
    expect(
      find.byWidgetPredicate((w) => w is ArtIcon && w.art == Art.lock),
      findsNWidgets(4),
    );
  });

  testWidgets('choosing an unlocked shell selects it; a locked one does not', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final save = await pumpPicker(
      tester,
      before: (save) => save.unlockShell(ShellStyle.dots),
    );
    expect(find.bySemanticsLabel('Yellow, selected'), findsOneWidget);

    await tester.tap(find.text('Stripes'));
    await tester.pumpAndSettle();
    expect(save.settings.shellStyle, ShellStyle.yellow);

    await tester.tap(find.text('Polka dots'));
    await tester.pumpAndSettle();
    expect(save.settings.shellStyle, ShellStyle.dots);
    expect(find.bySemanticsLabel('Polka dots, selected'), findsOneWidget);
    expect(find.bySemanticsLabel('Yellow, selected'), findsNothing);
    handle.dispose();
  });

  testWidgets('a locked shell is announced with its condition', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpPicker(tester);

    expect(
      find.bySemanticsLabel('Stripes, locked: Keep a 7-day Streak'),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('the names and conditions follow the language', (tester) async {
    await pumpPicker(tester, locale: 'vi');

    expect(find.text('Kẻ sọc'), findsOneWidget);
    expect(find.text('Giữ chuỗi 7 ngày'), findsOneWidget);
  });
}
