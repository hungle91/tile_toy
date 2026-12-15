import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/core/progress/save_service.dart';

const _xml = 'android/app/src/main/res/xml';

String _read(String name) =>
    File('$_xml/$name')
        .readAsStringSync()
        .replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');

String _section(String xml, String tag) =>
    RegExp('<$tag>(.*?)</$tag>', dotAll: true).firstMatch(xml)!.group(1)!;

void expectOnlySaveFiles(String rules) {
  expect(rules, isNot(contains('<exclude')));
  final includes = [
    for (final match in RegExp(
      r'<include\s+domain="file"\s+path="([^"]+)"\s*/>',
    ).allMatches(rules))
      match.group(1),
  ];
  expect(includes, unorderedEquals(FileSaveService.backedUpFiles));
  expect('<include'.allMatches(rules), hasLength(includes.length));
}

void main() {
  test('Android 11 and older back up only the save files', () {
    expectOnlySaveFiles(
      _section(_read('backup_rules.xml'), 'full-backup-content'),
    );
  });

  test('Android 12 and newer cloud backup holds only the save files', () {
    final xml = _read('data_extraction_rules.xml');
    expectOnlySaveFiles(_section(xml, 'cloud-backup'));
  });

  test('Android 12 and newer device transfer holds only the save files', () {
    final xml = _read('data_extraction_rules.xml');
    expectOnlySaveFiles(_section(xml, 'device-transfer'));
  });
}
