import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/build_website.dart';

void main() {
  final pages = websitePages();

  test('each language has a home page, a Privacy Policy and Terms of Use', () {
    expect(pages.keys.toSet(), {
      'index.html',
      'vi/index.html',
      'privacy/index.html',
      'privacy/vi/index.html',
      'terms/index.html',
      'terms/vi/index.html',
      'legal/privacy-policy/en.md',
      'legal/privacy-policy/vi.md',
      'legal/terms-of-use/en.md',
      'legal/terms-of-use/vi.md',
      '404.html',
      'sitemap.xml',
      'robots.txt',
    });
  });

  test('links to the markdown files point at the pages', () {
    for (final MapEntry(:key, :value) in pages.entries) {
      expect(value, isNot(contains('.md"')), reason: key);
    }
    expect(pages['privacy/index.html'], contains('href="/privacy/vi/"'));
    expect(pages['privacy/index.html'], contains('href="/terms/"'));
    expect(pages['privacy/vi/index.html'], contains('href="/privacy/"'));
    expect(pages['privacy/vi/index.html'], contains('href="/terms/vi/"'));
    expect(pages['terms/vi/index.html'], contains('href="/privacy/vi/"'));
  });

  test('the app can fetch each document as it is in docs/legal', () {
    expect(
      pages['legal/terms-of-use/vi.md'],
      File('docs/legal/terms-of-use/vi.md')
          .readAsStringSync()
          .replaceAll('\r\n', '\n'),
    );
  });

  test('a link around an email address is not linked twice', () {
    for (final key in pages.keys.where((key) => key.endsWith('.html'))) {
      final page = pages[key]!;
      expect(page, isNot(contains(RegExp('<a [^>]*><a '))), reason: key);
      expect(page, contains('href="mailto:support@xocami.com"'), reason: key);
    }
    expect(
      pages['privacy/index.html'],
      contains('<a href="mailto:support@xocami.com">support@xocami.com</a>'),
    );
  });

  test('a page declares its language and title, and renders tables', () {
    final vi = pages['privacy/vi/index.html']!;
    expect(vi, contains('<html lang="vi">'));
    expect(
      vi,
      contains('<title>Chính sách quyền riêng tư của Tile Toy</title>'),
    );
    expect(vi, contains('<table>'));
    expect(pages['terms/index.html'], contains('<html lang="en">'));
    expect(
      pages['terms/index.html'],
      contains('<link rel="canonical" href="$siteUrl/terms/">'),
    );
    expect(pages['vi/index.html'], contains('<html lang="vi">'));
  });

  test('each page names its translations, English by default', () {
    final home = pages['index.html']!;
    expect(home, contains('hreflang="vi" href="$siteUrl/vi/"'));
    expect(home, contains('hreflang="x-default" href="$siteUrl/"'));
    expect(
      pages['terms/vi/index.html'],
      contains('hreflang="en" href="$siteUrl/terms/"'),
    );
  });

  test('an English page sends ?language= on to its translation', () {
    expect(pages['index.html'], contains('{"vi":"/vi/"}'));
    expect(pages['privacy/index.html'], contains('{"vi":"/privacy/vi/"}'));
    expect(pages['terms/index.html'], contains('{"vi":"/terms/vi/"}'));
    for (final key in ['vi/index.html', 'privacy/vi/index.html', '404.html']) {
      expect(pages[key], isNot(contains('location.replace')), reason: key);
    }
  });

  test('every placeholder is filled, in every language', () {
    for (final MapEntry(:key, :value) in pages.entries) {
      expect(value, isNot(contains('{{')), reason: key);
    }
  });

  test('the store buttons say Coming soon until the app is out', () {
    expect(pages['index.html'], contains('Coming soon'));
    expect(pages['vi/index.html'], contains('Sắp ra mắt'));
  });

  test('the sitemap lists every page but the 404 page', () {
    expect(RegExp('<loc>').allMatches(pages['sitemap.xml']!).length, 6);
    expect(pages['sitemap.xml'], isNot(contains('404')));
  });

  test('the committed site matches tool/website and docs/legal', () {
    for (final MapEntry(:key, :value) in pages.entries) {
      final file = File('website/$key');
      expect(
        file.existsSync()
            ? file.readAsStringSync().replaceAll('\r\n', '\n')
            : null,
        value,
        reason:
            'website/$key is out of date: run '
            'dart run tool/build_website.dart',
      );
    }
  });
}
