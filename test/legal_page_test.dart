import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tile_toy/app/theme/theme.dart';
import 'package:tile_toy/features/legal/legal_loader.dart';
import 'package:tile_toy/features/legal/legal_page.dart';
import 'package:tile_toy/features/legal/markdown_view.dart';
import 'package:tile_toy/l10n/app_localizations.dart';

import 'fake_file_store.dart';

const _markdown = '''
# Title

Tom & "Jerry" <b>, **bold** and [a link](next.md).

- one
- two

1. first
2. second

| Data | Kept |
|---|---|
| Crash reports | 90 days |
''';

Widget _app(Widget child) => MaterialApp(
  theme: buildAppTheme(),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

/// The copy built into the app. rootBundle keeps a loaded asset's future,
/// which a later test's fake clock never completes.
class _BuiltIn extends AssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(utf8.encode('# Built in'));
}

void main() {
  group('MarkdownView', () {
    testWidgets('draws text as written, lists and tables', (tester) async {
      await tester.pumpWidget(
        _app(MarkdownView(data: _markdown, onLink: (_) {})),
      );
      expect(find.text('Title'), findsOneWidget);
      expect(
        find.text('Tom & "Jerry" <b>, bold and a link.', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('•'), findsNWidgets(2));
      expect(find.text('2.'), findsOneWidget);
      expect(find.byType(Table), findsOneWidget);
      expect(find.text('90 days', findRichText: true), findsOneWidget);
    });

    testWidgets('a tap on a link gives its href', (tester) async {
      final links = <String>[];
      await tester.pumpWidget(
        _app(MarkdownView(data: _markdown, onLink: links.add)),
      );
      await tester.tapOnText(find.textRange.ofSubstring('a link'));
      expect(links, ['next.md']);
    });
  });

  group('LegalPage', () {
    late List<Uri> opened;
    late bool opens;

    Future<void> pump(WidgetTester tester, String text) async {
      opened = [];
      final router = GoRouter(
        initialLocation: '/settings/privacy',
        routes: [
          GoRoute(
            path: '/settings/privacy',
            builder: (context, state) => Scaffold(
              body: LegalPage(
                document: LegalDocument.privacy,
                loader: LegalLoader(
                  cache: FakeFileStore(),
                  assets: _BuiltIn(),
                  fetch: (_, _) async => (text: text, etag: null),
                ),
                openLink: (uri) async {
                  opened.add(uri);
                  return opens;
                },
              ),
            ),
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp.router(
          theme: buildAppTheme(),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the website copy once it arrives', (tester) async {
      opens = true;
      await pump(tester, '# Newer policy\n\nChanged.');
      expect(find.text('Newer policy'), findsOneWidget);
      expect(find.text('Changed.', findRichText: true), findsOneWidget);
    });

    testWidgets('other links open outside the page', (tester) async {
      opens = true;
      await pump(
        tester,
        '# P\n\n[mail](mailto:support@xocami.com) [web](https://example.com/a)',
      );
      await tester.tapOnText(find.textRange.ofSubstring('mail'));
      await tester.tapOnText(find.textRange.ofSubstring('web'));
      expect(opened, [
        Uri.parse('mailto:support@xocami.com'),
        Uri.parse('https://example.com/a'),
      ]);
    });

    testWidgets('a link that cannot open shows a message', (tester) async {
      opens = false;
      await pump(tester, '# P\n\n[web](https://example.com/a)');
      await tester.tapOnText(find.textRange.ofSubstring('web'));
      await tester.pumpAndSettle();
      expect(find.text('Could not open the page.'), findsOneWidget);
    });
  });
}
