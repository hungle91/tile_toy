import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/features/journey/level.dart';
import 'package:tile_toy/features/toy_box/solved_images.dart';

import 'fake_file_store.dart';

void main() {
  late final List<Stage> stages;
  setUpAll(() async {
    stages = await loadStages((asset) async => File(asset).readAsStringSync());
  });

  Future<SaveService> newSave() => FileSaveService.load(
    FakeFileStore(),
    now: () => DateTime(2026, 12, 15, 9),
  );

  Level levelOf(String imageId, int stage) =>
      stages[stage - 1].levels.firstWhere((l) => l.imageId == imageId);

  Future<void> solve(SaveService save, Level level) => save.recordLevel(
    level.id,
    stars: 1,
    moves: 50,
    time: const Duration(seconds: 60),
  );

  test('nothing is solved before any Game is', () async {
    expect(solvedImageIds(stages, await newSave()), isEmpty);
  });

  test('a solved Level solves its image, once for two Levels', () async {
    final save = await newSave();
    await solve(save, levelOf('journey_01', 1));
    expect(solvedImageIds(stages, save), {'journey_01'});

    await solve(save, levelOf('journey_01', 2));
    expect(solvedImageIds(stages, save), {'journey_01'});

    await solve(save, levelOf('journey_40', 2));
    expect(solvedImageIds(stages, save), {'journey_01', 'journey_40'});
  });

  test('a solved Daily date solves the image of that date', () async {
    final save = await newSave();
    await save.recordDaily(
      '2026-12-14',
      moves: 80,
      time: const Duration(seconds: 90),
    );
    expect(solvedImageIds(stages, save), {'daily_12'});
  });
}
