import 'dart:io';

import 'package:markdown/markdown.dart';

/// Builds the website's Privacy Policy and Terms of Use pages from
/// `docs/legal`. Run from the repository root after editing those files:
///
///     dart run tool/build_legal_pages.dart
void main() {
  for (final MapEntry(:key, :value)
      in legalPages((path) => File(path).readAsStringSync()).entries) {
    File('website/$key')
      ..createSync(recursive: true)
      ..writeAsStringSync(value);
    stdout.writeln('website/$key');
  }
}

const siteUrl = 'https://tiletoy.xocami.com';

/// The folder in `docs/legal` of each document, and its path on the site.
const _documents = {'privacy-policy': 'privacy', 'terms-of-use': 'terms'};
const _languages = ['en', 'vi'];

String _pagePath(String document, String language) =>
    '/${_documents[document]}/${language == 'en' ? '' : '$language/'}';

/// Every page, by its path under `website/`. [read] returns a file's text.
Map<String, String> legalPages(String Function(String path) read) => {
  for (final document in _documents.keys)
    for (final language in _languages)
      '${_pagePath(document, language).substring(1)}index.html': _page(
        document,
        language,
        read('docs/legal/$document/$language.md').replaceAll('\r\n', '\n'),
      ),
};

String _page(String document, String language, String source) {
  final title = RegExp(r'^# (.+)$', multiLine: true).firstMatch(source)![1]!;
  // Links between the markdown files, such as `vi.md` or
  // `../terms-of-use/en.md`, become links between the pages.
  final linked = source.replaceAllMapped(
    RegExp(r'\]\((?:\.\./([a-z-]+)/)?([a-z]+)\.md\)'),
    (match) => '](${_pagePath(match[1] ?? document, match[2]!)})',
  );
  // GitHub's block syntaxes for tables, without its autolinks, which would
  // link `support@xocami.com` again inside its own link.
  final body = markdownToHtml(
    linked,
    extensionSet: ExtensionSet(ExtensionSet.gitHubFlavored.blockSyntaxes, []),
  );
  final alternates = [
    for (final other in _languages)
      '<link rel="alternate" hreflang="$other" '
          'href="$siteUrl${_pagePath(document, other)}">',
  ].join('\n');
  return '''
<!DOCTYPE html>
<html lang="$language">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>$title</title>
<link rel="canonical" href="$siteUrl${_pagePath(document, language)}">
$alternates
<style>
body { margin: 0; background: #F4EBD6; color: #4A3626; font: 17px/1.6 system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; }
main { max-width: 46rem; margin: 0 auto; padding: 2rem 1.25rem 4rem; }
h1, h2, h3 { line-height: 1.25; }
h1 { font-size: 2rem; }
h2 { margin-top: 2.5rem; }
a { color: #4A3626; text-decoration-color: #D99E1B; text-decoration-thickness: 2px; }
table { border-collapse: collapse; width: 100%; background: #FFF9EA; }
th, td { border: 1px solid #E8DBC0; padding: 0.5rem 0.75rem; text-align: left; vertical-align: top; }
th { background: #FCEBB0; }
</style>
</head>
<body>
<main>
$body</main>
</body>
</html>
''';
}
