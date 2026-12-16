import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/features/share/share_image.dart';

void main() {
  late Directory temp;
  setUp(() async => temp = await Directory.systemTemp.createTemp('share'));
  tearDown(() => temp.delete(recursive: true));

  final png = Uint8List.fromList([1, 2, 3]);
  const origin = Rect.fromLTWH(1, 2, 3, 4);

  test('the sheet gets the image as a file, deleted once it closes', () async {
    var path = '';
    final share = shareThroughSheet(
      directory: () async => temp,
      send: (file, from) async {
        path = file;
        expect(File(file).readAsBytesSync(), png);
        expect(from, origin);
      },
    );

    await share(png, origin);

    expect(path, endsWith('.png'));
    expect(File(path).existsSync(), isFalse);
  });

  test('the file is deleted when the sheet fails too', () async {
    final share = shareThroughSheet(
      directory: () async => temp,
      send: (_, _) async => throw const FileSystemException('no sheet'),
    );

    await expectLater(share(png, origin), throwsA(isA<FileSystemException>()));

    expect(temp.listSync(), isEmpty);
  });

  test('a share that worked stays one when the file is already gone', () async {
    final share = shareThroughSheet(
      directory: () async => temp,
      send: (file, _) => File(file).delete(),
    );

    await share(png, origin);
  });

  test('a launch clears the images left by an earlier one', () async {
    // share_plus copies what it shares on Android into its own folder.
    File('${temp.path}/share_plus/tile-toy.png').createSync(recursive: true);
    File('${temp.path}/tile-toy.png').createSync();
    File('${temp.path}/other').createSync();

    await clearSharedImages(temp);

    expect(temp.listSync().map((e) => e.uri.pathSegments.last), ['other']);
  });

  test('a launch with nothing to clear does nothing', () async {
    await clearSharedImages(temp);
    expect(temp.listSync(), isEmpty);
  });
}
