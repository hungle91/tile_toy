import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/build_legal_pages.dart';

void main() {
  final pages = legalPages((path) => File(path).readAsStringSync());

  test('each document has an English and a Vietnamese page', () {
    expect(pages.keys, {
      'privacy/index.html',
      'privacy/vi/index.html',
      'terms/index.html',
      'terms/vi/index.html',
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

  test('a link around an email address is not linked twice', () {
    for (final MapEntry(:key, :value) in pages.entries) {
      expect(value, isNot(contains(RegExp('<a [^>]*><a '))), reason: key);
      expect(
        value,
        contains('<a href="mailto:support@xocami.com">support@xocami.com</a>'),
        reason: key,
      );
    }
  });

  test('a page declares its language and title, and renders tables', () {
    final vi = pages['privacy/vi/index.html']!;
    expect(vi, contains('<html lang="vi">'));
    expect(vi, contains('<title>Chính sách quyền riêng tư của Tile Toy</title>'));
    expect(vi, contains('<table>'));
    expect(pages['terms/index.html'], contains('<html lang="en">'));
    expect(
      pages['terms/index.html'],
      contains('<link rel="canonical" href="$siteUrl/terms/">'),
    );
  });

  test('the committed pages match docs/legal', () {
    for (final MapEntry(:key, :value) in pages.entries) {
      final file = File('website/$key');
      expect(
        file.existsSync()
            ? file.readAsStringSync().replaceAll('\r\n', '\n')
            : null,
        value,
        reason:
            'website/$key is out of date: run '
            'dart run tool/build_legal_pages.dart',
      );
    }
  });
}
