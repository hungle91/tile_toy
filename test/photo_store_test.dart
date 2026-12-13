import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/features/photo_import/collection.dart';
import 'package:tile_toy/features/photo_import/photo_store.dart';

import 'fake_file_store.dart';
import 'fake_photo_store.dart';

void main() {
  late Directory support;
  setUp(() => support = Directory.systemTemp.createTempSync('photos'));
  tearDown(() => support.deleteSync(recursive: true));

  test('a Photo is stored as a JPEG file, read back at its size, and '
      'deleted', () async {
    final store = await FilePhotoStore.open(support);
    final photo = await createTestImage(width: 64, height: 64);
    await store.write('a', photo);

    final file = File('${support.path}/photos/a.jpg');
    expect(file.readAsBytesSync().take(2), [0xFF, 0xD8]);
    expect(await store.ids(), {'a'});
    final read = await store.read('a');
    expect((read.width, read.height), (64, 64));

    await store.delete('a');
    expect(await store.ids(), isEmpty);
    await store.delete('a');
  });

  test('a write that never finished is cleared at the next launch', () async {
    File('${support.path}/photos/b.jpg.tmp')
      ..createSync(recursive: true)
      ..writeAsStringSync('half');
    final store = await FilePhotoStore.open(support);
    expect(await store.ids(), isEmpty);
    expect(Directory('${support.path}/photos').listSync(), isEmpty);
  });

  test('the launch drops Photos without a file and files without a '
      'Photo', () async {
    var now = DateTime(2026, 12, 13, 9);
    final save = await FileSaveService.load(FakeFileStore(), now: () => now);
    final store = FakePhotoStore();
    final photo = await createTestImage(width: 8, height: 8);
    final kept = (await addToCollection(save, store, photo))!;
    now = DateTime(2026, 12, 14, 9);
    final lost = (await addToCollection(save, store, photo))!;
    store.photos.remove(lost);
    store.photos['orphan'] = photo;

    await syncCollection(save, store);
    expect(save.photos, [kept]);
    expect(await store.ids(), {kept});
  });

  test('adding past the allowance writes no file', () async {
    final save = await FileSaveService.load(FakeFileStore());
    final store = FakePhotoStore();
    final photo = await createTestImage(width: 8, height: 8);
    expect(await addToCollection(save, store, photo), isNotNull);
    expect(await addToCollection(save, store, photo), isNull);
    expect(store.photos, hasLength(1));
  });
}
