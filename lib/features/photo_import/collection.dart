import 'dart:math';
import 'dart:ui' as ui;

import '../../core/progress/save_service.dart';
import 'photo_store.dart';

// The file is written before the save names it and deleted after the save
// forgets it, so a crash in between leaves at most a file nobody names,
// which [syncCollection] deletes at the next launch.

/// Adds [photo] to My Collection and gives its id, or null when today's
/// allowance is spent. Throws when the file cannot be written.
Future<String?> addToCollection(
  SaveService save,
  PhotoStore store,
  ui.Image photo,
) async {
  if (save.photosLeftToday == 0) return null;
  final id = [
    DateTime.now().microsecondsSinceEpoch,
    Random.secure().nextInt(1 << 32),
  ].map((part) => part.toRadixString(36)).join('-');
  await store.write(id, photo);
  if (await save.addPhoto(id)) return id;
  await store.delete(id);
  return null;
}

/// Takes Photo [id] out of My Collection and deletes its file.
Future<void> removeFromCollection(
  SaveService save,
  PhotoStore store,
  String id,
) async {
  await save.removePhoto(id);
  await store.delete(id);
}

/// Drops the Photos whose file is missing, as after an OS backup restore,
/// and deletes the files no Photo names.
Future<void> syncCollection(SaveService save, PhotoStore store) async {
  final files = await store.ids();
  final named = save.photos.toSet();
  for (final id in named.difference(files)) {
    await save.removePhoto(id);
  }
  for (final id in files.difference(named)) {
    await store.delete(id);
  }
}
