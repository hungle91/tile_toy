import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/core/config.dart';
import 'package:tile_toy/core/images/puzzle_images.dart';
import 'package:tile_toy/features/journey/level.dart';
import 'package:tile_toy/features/toy_box/albums.dart';

void main() {
  late final List<Stage> stages;
  setUpAll(() async {
    stages = await loadStages((asset) async => File(asset).readAsStringSync());
  });

  bool bundled(String id) => File(assetPath(id)).existsSync();

  test('every Level picture is bundled', () {
    for (final level in stages.expand((stage) => stage.levels)) {
      expect(bundled(level.imageId), isTrue, reason: level.imageId);
    }
  });

  test('the Quick play and First Game picture is bundled', () {
    expect(bundled(AppConfig.quickPlayImageId), isTrue);
  });

  test('each of the 40 Journey pictures is used at two board sizes', () {
    final sizes = <String, Set<int>>{};
    for (final level in stages.expand((stage) => stage.levels)) {
      (sizes[level.imageId] ??= {}).add(level.size);
    }
    expect(sizes.length, 40);
    for (final entry in sizes.entries) {
      expect(entry.value.length, 2, reason: entry.key);
    }
  });

  test('the albums hold every picture once, all bundled', () {
    final ids = albums.expand((album) => album.imageIds).toList();
    expect(ids.toSet().length, ids.length);
    expect(ids.where((id) => id.startsWith('journey_')).length, 40);
    expect(ids.where((id) => id.startsWith('daily_')).length, 30);
    expect(ids.every(bundled), isTrue);
    expect(albums.map((album) => album.id), AlbumId.values);
    expect(albums.take(5).every((album) => album.imageIds.length == 8), isTrue);
  });
}
