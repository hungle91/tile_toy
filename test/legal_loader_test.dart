import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/features/legal/legal_loader.dart';

import 'fake_file_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LegalLoader', () {
    late FakeFileStore cache;
    late List<(Uri, String?)> requests;
    LegalText? reply;

    LegalLoader loader() => LegalLoader(
      cache: cache,
      fetch: (uri, etag) async {
        requests.add((uri, etag));
        return reply;
      },
    );

    setUp(() {
      cache = FakeFileStore();
      requests = [];
      reply = null;
    });

    test(
      'shows the built-in copy, then the website copy, and keeps it',
      () async {
        reply = (text: '# New terms', etag: '"v2"');
        final texts = await loader().watch(LegalDocument.terms, 'vi').toList();
        expect(texts.first, startsWith('# Điều khoản sử dụng'));
        expect(texts.last, '# New terms');
        expect(requests, [
          (
            Uri.parse('https://tiletoy.xocami.com/legal/terms-of-use/vi.md'),
            null,
          ),
        ]);
        expect(jsonDecode(cache.files['terms-of-use.vi.json']!), {
          'text': '# New terms',
          'etag': '"v2"',
        });
      },
    );

    test(
      'next time shows the kept copy and asks only for a newer one',
      () async {
        reply = (text: '# New terms', etag: '"v2"');
        await loader().watch(LegalDocument.terms, 'en').drain<void>();
        reply = null;
        final texts = await loader().watch(LegalDocument.terms, 'en').toList();
        expect(texts, ['# New terms']);
        expect(requests.last.$2, '"v2"');
      },
    );

    test('offline, the built-in copy stays', () async {
      final texts = await loader().watch(LegalDocument.privacy, 'en').toList();
      expect(texts, hasLength(1));
      expect(texts.single, startsWith('# Tile Toy Privacy Policy'));
      expect(cache.files, isEmpty);
    });

    test('a language without a built-in copy falls back to English', () async {
      final texts = await loader().watch(LegalDocument.privacy, 'xx').toList();
      expect(texts.single, startsWith('# Tile Toy Privacy Policy'));
    });

    test('a damaged kept copy is ignored', () async {
      cache.files['privacy-policy.en.json'] = '{not json';
      final texts = await loader().watch(LegalDocument.privacy, 'en').toList();
      expect(texts.single, startsWith('# Tile Toy Privacy Policy'));
      expect(requests.single.$2, isNull);
    });

    test('the new text shows even when it cannot be kept', () async {
      cache.failWrites = true;
      reply = (text: '# New', etag: null);
      final texts = await loader().watch(LegalDocument.privacy, 'en').toList();
      expect(texts.last, '# New');
    });
  });

  group('fetchLegalText', () {
    late HttpServer server;
    late Uri uri;
    late void Function(HttpRequest request) respond;

    setUp(() async {
      // The test binding answers every request with 400; these need a real
      // server.
      final overrides = HttpOverrides.current;
      HttpOverrides.global = null;
      addTearDown(() => HttpOverrides.global = overrides);
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      uri = Uri.parse('http://127.0.0.1:${server.port}/legal/doc.md');
      server.listen((request) => respond(request));
    });

    tearDown(() => server.close(force: true));

    void send(HttpRequest request, int status, String body, {String? etag}) {
      request.response.statusCode = status;
      if (etag != null) request.response.headers.set('etag', etag);
      request.response
        ..write(body)
        ..close();
    }

    test('returns the text and its ETag, and sends If-None-Match', () async {
      String? asked;
      respond = (request) {
        asked = request.headers.value('if-none-match');
        send(request, 200, '# Doc\r\n\r\nText', etag: '"a"');
      };
      expect(await fetchLegalText(uri, '"old"'), (
        text: '# Doc\n\nText',
        etag: '"a"',
      ));
      expect(asked, '"old"');
    });

    test('is null when unchanged, missing, or not markdown', () async {
      for (final (status, body) in [
        (304, ''),
        (404, '# Not found'),
        (200, '  \n'),
        (200, '<!DOCTYPE html><html></html>'),
      ]) {
        respond = (request) => send(request, status, body);
        expect(await fetchLegalText(uri, null), isNull, reason: '$status');
      }
    });

    test('is null when the text is too large', () async {
      respond = (request) => send(request, 200, '#${'a' * legalMaxBytes}');
      expect(await fetchLegalText(uri, null), isNull);
    });

    test('is null when the website is too slow', () async {
      respond = (request) {};
      expect(
        await fetchLegalText(
          uri,
          null,
          timeout: const Duration(milliseconds: 200),
        ),
        isNull,
      );
    });
  });
}
