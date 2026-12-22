import 'dart:convert';
import 'dart:io';

import 'package:markdown/markdown.dart';

/// Builds the website from `tool/website/` and `docs/legal`, and compiles
/// the game rules of `packages/puzzle_core` for its try-it board. Run from
/// the repository root after editing any of them:
///
///     dart run tool/build_website.dart
void main() {
  for (final MapEntry(:key, :value) in websitePages().entries) {
    File('website/$key')
      ..createSync(recursive: true)
      ..writeAsStringSync(value);
    stdout.writeln('website/$key');
  }
  const core = 'website/assets/core.js';
  final compile = Process.runSync(Platform.resolvedExecutable, [
    'compile',
    'js',
    '-O4',
    '--no-source-maps',
    '-o',
    core,
    'tool/website/core.dart',
  ]);
  if (compile.exitCode != 0) {
    stderr
      ..write(compile.stdout)
      ..write(compile.stderr);
    exit(compile.exitCode);
  }
  final deps = File('$core.deps');
  if (deps.existsSync()) deps.deleteSync();
  stdout.writeln(core);
}

const siteUrl = 'https://tiletoy.xocami.com';

/// The store pages, empty until the app is out: the buttons then read
/// Coming soon and link nowhere.
const _storeUrls = {'Google Play': '', 'App Store': ''};

/// The folder in `docs/legal` of each document, and its folder on the site.
const _documents = {'privacy-policy': 'privacy', 'terms-of-use': 'terms'};

/// Every language with a file in `tool/website/strings/`, English first.
/// Each one also needs both documents in `docs/legal`.
List<String> get _languages {
  final names = [
    for (final file in Directory('tool/website/strings').listSync())
      file.uri.pathSegments.last.replaceAll('.json', ''),
  ]..sort();
  return ['en', ...names.where((name) => name != 'en')];
}

/// The path of [page], `''` for home or a folder of [_documents], in
/// [language].
String _path(String page, String language) =>
    '/${page.isEmpty ? '' : '$page/'}${language == 'en' ? '' : '$language/'}';

/// Every file of the site, by its path under `website/`.
Map<String, String> websitePages() {
  final languages = _languages;
  final strings = {
    for (final language in languages)
      language: (jsonDecode(
        File('tool/website/strings/$language.json').readAsStringSync(),
      ) as Map<String, dynamic>).cast<String, String>(),
  };
  final home = File('tool/website/home.html')
      .readAsStringSync()
      .replaceAll('\r\n', '\n');
  final pages = <String, String>{};
  final urls = <String>[];

  void add(
    String page,
    String language,
    String title,
    String main, {
    String? description,
    bool play = false,
  }) {
    final path = _path(page, language);
    pages['${path.substring(1)}index.html'] = _layout(
      strings: strings[language]!,
      language: language,
      languages: languages,
      names: {for (final l in languages) l: strings[l]!['languageName']!},
      page: page,
      title: title,
      description: description,
      main: main,
      play: play,
    );
    urls.add('$siteUrl$path');
  }

  for (final language in languages) {
    final text = strings[language]!;
    final screens =
        Directory('website/assets/img/screens/$language').existsSync()
        ? language
        : 'en';
    add(
      '',
      language,
      text['metaTitle']!,
      _fill(home, language, {
        for (final MapEntry(:key, :value) in text.entries) key: _escape(value),
        'stores': _stores(text),
        'screens': screens,
      }),
      description: text['metaDescription'],
      play: true,
    );
  }
  for (final MapEntry(key: document, value: page) in _documents.entries) {
    for (final language in languages) {
      final source = File('docs/legal/$document/$language.md')
          .readAsStringSync()
          .replaceAll('\r\n', '\n');
      // The app fetches the newest text from here (LegalLoader).
      pages['legal/$document/$language.md'] = source;
      final title = RegExp(
        r'^# (.+)$',
        multiLine: true,
      ).firstMatch(source)![1]!;
      // Links between the markdown files, such as `vi.md` or
      // `../terms-of-use/en.md`, become links between the pages.
      final linked = source.replaceAllMapped(
        RegExp(r'\]\((?:\.\./([a-z-]+)/)?([a-z]+)\.md\)'),
        (match) => '](${_path(_documents[match[1] ?? document]!, match[2]!)})',
      );
      // GitHub's block syntaxes for tables, without its autolinks, which
      // would link `support@xocami.com` again inside its own link.
      final body = markdownToHtml(
        linked,
        extensionSet: ExtensionSet(
          ExtensionSet.gitHubFlavored.blockSyntaxes,
          [],
        ),
      );
      add(
        page,
        language,
        title,
        '<div class="wrap prose">\n$body</div>',
        description: strings[language]!['${page}Description'],
      );
    }
  }

  final en = strings['en']!;
  pages['404.html'] = _layout(
    strings: en,
    language: 'en',
    languages: languages,
    names: const {},
    page: null,
    title: en['notFoundTitle']!,
    main:
        '<div class="wrap not-found">\n'
        '<h1>${_escape(en['notFoundTitle']!)}</h1>\n'
        '<p>${_escape(en['notFoundText']!)}</p>\n'
        '<a class="btn btn-primary" href="/">'
        '${_escape(en['notFoundHome']!)}</a>\n</div>',
  );
  pages['sitemap.xml'] = [
    '<?xml version="1.0" encoding="UTF-8"?>',
    '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">',
    for (final url in urls) '<url><loc>$url</loc></url>',
    '</urlset>',
    '',
  ].join('\n');
  pages['robots.txt'] =
      'User-agent: *\nAllow: /\nSitemap: $siteUrl/sitemap.xml\n';
  return pages;
}

String _escape(String text) => const HtmlEscape().convert(text);

/// Replaces each `{{key}}` in [template] with its value in [values].
String _fill(String template, String language, Map<String, String> values) =>
    template.replaceAllMapped(
      RegExp(r'\{\{(\w+)\}\}'),
      (match) =>
          values[match[1]] ??
          (throw StateError('$language.json has no "${match[1]}"')),
    );

String _stores(Map<String, String> text) {
  final buttons = [
    for (final MapEntry(key: store, value: url) in _storeUrls.entries)
      url.isEmpty
          ? '<span class="store is-soon"><span class="store-name">$store'
                '</span> <span class="store-note">'
                '${_escape(text['storeSoon']!)}</span></span>'
          : '<a class="store" href="$url"><span class="store-name">$store'
                '</span></a>',
  ];
  return '<div class="stores" role="group" '
      'aria-label="${_escape(text['storesLabel']!)}">${buttons.join()}</div>';
}

/// A whole page around [main]. [page] is null for the 404 page, which is
/// served at every missing path and so has no other languages.
String _layout({
  required Map<String, String> strings,
  required String language,
  required List<String> languages,
  required Map<String, String> names,
  required String? page,
  required String title,
  required String main,
  String? description,
  bool play = false,
}) {
  String t(String key) => _escape(strings[key]!);
  final home = _path('', language);
  final head = <String>[
    '<title>${_escape(title)}</title>',
    if (description != null)
      '<meta name="description" content="${_escape(description)}">',
    if (page == null)
      '<meta name="robots" content="noindex">'
    else ...[
      '<link rel="canonical" href="$siteUrl${_path(page, language)}">',
      for (final other in languages)
        '<link rel="alternate" hreflang="$other" '
            'href="$siteUrl${_path(page, other)}">',
      '<link rel="alternate" hreflang="x-default" '
          'href="$siteUrl${_path(page, 'en')}">',
      '<meta property="og:type" content="website">',
      '<meta property="og:site_name" content="${t('appName')}">',
      '<meta property="og:title" content="${_escape(title)}">',
      if (description != null)
        '<meta property="og:description" content="${_escape(description)}">',
      '<meta property="og:url" content="$siteUrl${_path(page, language)}">',
      '<meta property="og:image" content="$siteUrl/assets/img/og.jpg">',
      '<meta property="og:image:width" content="1200">',
      '<meta property="og:image:height" content="630">',
      '<meta name="twitter:card" content="summary_large_image">',
    ],
    // The app opens the English page with `?language=` set to its locale;
    // this sends it on to that translation when the site has one.
    if (page != null && language == 'en' && languages.length > 1)
      '<script>(function(){var q=new URLSearchParams(location.search),'
          'l=(q.get("language")||q.get("lang")||q.get("locale")||"")'
          '.toLowerCase().replace(/_/g,"-"),'
          'p=${jsonEncode({for (final other in languages.skip(1)) other.toLowerCase(): _path(page, other)})},'
          'b=l.split("-")[0],h=Object.hasOwn,t=h(p,l)?p[l]:h(p,b)?p[b]:0;'
          'if(t)location.replace(t+location.hash)})()</script>',
  ];
  final switcher = page == null
      ? ''
      : '<nav class="languages" aria-label="${t('languageLabel')}">${[for (final other in languages) '<a href="${_path(page, other)}" hreflang="$other" lang="$other"'
              '${other == language ? ' aria-current="page"' : ''}>'
              '${_escape(names[other]!)}</a>'].join()}</nav>';
  final playText = {
    for (final key in strings.keys.where((key) => key.startsWith('play')))
      key: strings[key],
  };
  return '''
<!DOCTYPE html>
<html lang="$language">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
${head.join('\n')}
<meta name="theme-color" content="#F4EBD6">
<link rel="icon" href="/favicon.ico" sizes="48x48">
<link rel="icon" href="/assets/img/icon-192.png" type="image/png" sizes="192x192">
<link rel="apple-touch-icon" href="/assets/img/apple-touch-icon.png">
<link rel="preload" href="/assets/fonts/baloo2-bold.woff2" as="font" type="font/woff2" crossorigin>
<link rel="preload" href="/assets/fonts/baloo2-medium.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="/assets/site.css">
</head>
<body>
<a class="skip" href="#main">${t('skip')}</a>
<header class="site-header">
<div class="wrap header-row">
<a class="brand" href="$home"><img src="/assets/img/logo-96.webp" width="40" height="40" alt=""><span>${t('appName')}</span></a>
<nav class="site-nav" aria-label="${t('navLabel')}"><a href="$home#play">${t('navPlay')}</a><a href="$home#features">${t('navFeatures')}</a></nav>
$switcher
</div>
</header>
<main id="main">
$main
</main>
<footer class="site-footer">
<div class="wrap footer-row">
<div>
<a class="brand" href="$home"><img src="/assets/img/logo-96.webp" width="40" height="40" alt=""><span>${t('appName')}</span></a>
<p>${t('footerTagline')}</p>
</div>
<nav aria-label="${t('footerNav')}"><a href="${_path('privacy', language)}">${t('privacy')}</a><a href="${_path('terms', language)}">${t('terms')}</a><a href="mailto:support@xocami.com">${t('contact')}: support@xocami.com</a></nav>
<p class="copyright">© 2026 <a href="https://xocami.com/">Xocami Studio</a></p>
</div>
</footer>
${play ? '<script type="application/json" id="play-text">${jsonEncode(playText).replaceAll('</', r'<\/')}</script>\n<script src="/assets/core.js" defer></script>\n<script src="/assets/play.js" defer></script>\n<script src="/assets/home.js" defer></script>\n' : ''}</body>
</html>
''';
}
