import 'dart:convert';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:tile_toy/features/photo_import/photo_store.dart';

/// Photos in memory. [image] always shows one transparent pixel.
class FakePhotoStore implements PhotoStore {
  final Map<String, ui.Image> photos = {};
  bool failWrites = false;

  static final _pixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
    '60e6kgAAAABJRU5ErkJggg==',
  );

  @override
  Future<Set<String>> ids() async => photos.keys.toSet();

  @override
  Future<void> write(String id, ui.Image photo) async {
    if (failWrites) throw Exception('disk full');
    photos[id] = photo.clone();
  }

  @override
  Future<ui.Image> read(String id) async => photos[id]!;

  @override
  ImageProvider image(String id) => MemoryImage(_pixel);

  @override
  Future<void> delete(String id) async => photos.remove(id);
}
