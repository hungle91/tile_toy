import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/progress/file_store.dart';

/// The Privacy Policy and the Terms of Use.
enum LegalDocument {
  privacy('privacy-policy'),
  terms('terms-of-use');

  const LegalDocument(this.folder);

  /// Its folder in `docs/legal`, and under `/legal/` on the website.
  final String folder;

  /// The document whose [folder] is [name], or null.
  static LegalDocument? byFolder(String name) =>
      values.where((document) => document.folder == name).firstOrNull;
}

/// A document's text and the ETag the website sent with it.
typedef LegalText = ({String text, String? etag});

/// Fetches [uri]. Null when it is unchanged since [etag], or cannot be had.
typedef LegalFetch = Future<LegalText?> Function(Uri uri, String? etag);

/// The text of a [LegalDocument]: the newest copy kept on the device at
/// once, then the website's copy when it has changed. Editing the markdown
/// in `docs/legal` and publishing the website updates released apps.
class LegalLoader {
  LegalLoader({
    required this.cache,
    AssetBundle? assets,
    this.fetch = fetchLegalText,
    Uri? base,
  }) : assets = assets ?? rootBundle,
       base = base ?? Uri.parse('https://tiletoy.xocami.com/legal/');

  /// Where the last fetched copies are kept.
  final FileStore cache;

  /// Holds `docs/legal`, the copies the app was built with.
  final AssetBundle assets;
  final LegalFetch fetch;
  final Uri base;

  /// The text to show now, then the website's newer text if it has one.
  /// Offline, or when the website fails, the first text stays.
  Stream<String> watch(LegalDocument document, String language) async* {
    final name = '${document.folder}.$language.json';
    final cached = await _readCache(name);
    yield cached?.text ?? await _bundled(document, language);
    final fresh = await fetch(
      base.resolve('${document.folder}/$language.md'),
      cached?.etag,
    );
    if (fresh == null) return;
    // Kept before it is shown: a page closed by then cancels this stream.
    try {
      await cache.write(
        name,
        jsonEncode({'text': fresh.text, 'etag': fresh.etag}),
      );
    } on FileSystemException {
      // Shown anyway; fetched again next time.
    }
    yield fresh.text;
  }

  Future<LegalText?> _readCache(String name) async {
    try {
      return switch (jsonDecode(await cache.read(name) ?? 'null')) {
        {'text': final String text, 'etag': final String? etag} => (
          text: text,
          etag: etag,
        ),
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }

  /// The copy the app was built with, in English when [language] has none.
  Future<String> _bundled(LegalDocument document, String language) async {
    try {
      return await assets.loadString(
        'docs/legal/${document.folder}/$language.md',
      );
    } on FlutterError {
      return assets.loadString('docs/legal/${document.folder}/en.md');
    }
  }
}

/// Longest wait for the whole download.
const legalFetchTimeout = Duration(seconds: 10);

/// Largest text accepted, far above any real document.
const legalMaxBytes = 512 * 1024;

/// Gets [uri] with `If-None-Match: etag`. Null on 304, any other status,
/// an error, a timeout, more than [legalMaxBytes], or a body that is empty
/// or looks like an HTML page rather than markdown.
Future<LegalText?> fetchLegalText(
  Uri uri,
  String? etag, {
  Duration timeout = legalFetchTimeout,
}) async {
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    return await _get(client, uri, etag).timeout(timeout);
  } on Exception {
    return null;
  } finally {
    client.close(force: true);
  }
}

Future<LegalText?> _get(HttpClient client, Uri uri, String? etag) async {
  final request = await client.getUrl(uri);
  if (etag != null) request.headers.set(HttpHeaders.ifNoneMatchHeader, etag);
  final response = await request.close();
  if (response.statusCode != HttpStatus.ok) return null;
  final bytes = BytesBuilder(copy: false);
  await for (final chunk in response) {
    bytes.add(chunk);
    if (bytes.length > legalMaxBytes) return null;
  }
  final text = utf8.decode(bytes.takeBytes()).replaceAll('\r\n', '\n');
  final start = text.trimLeft();
  if (start.isEmpty || start.startsWith('<')) return null;
  return (text: text, etag: response.headers.value(HttpHeaders.etagHeader));
}
