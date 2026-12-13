import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/features/journey/level.dart';

import 'fake_file_store.dart';

void main() {
  Future<List<Stage>> stagesFromFiles() =>
      loadStages((asset) async => File(asset).readAsStringSync());

  Future<void> starAll(SaveService save, Stage stage, {int stars = 1}) async {
    for (final level in stage.levels) {
      await save.recordLevel(
        level.id,
        stars: stars,
        moves: level.par,
        time: Duration.zero,
      );
    }
  }

  test('Journey has three Stages: 20 Levels at 3x3, 30 at 4x4, 30 at '
      '5x5', () async {
    final stages = await stagesFromFiles();
    expect([for (final s in stages) s.number], [1, 2, 3]);
    expect([for (final s in stages) s.size], [3, 4, 5]);
    expect([for (final s in stages) s.levels.length], [20, 30, 30]);
    for (final stage in stages) {
      expect(stage.levels.every((level) => level.size == stage.size), isTrue);
    }
    expect([for (final s in stages) s.starsToOpen], [0, 0, 90]);
  });

  test('Stage 2 opens when every Level of Stage 1 has a star', () async {
    final stages = await stagesFromFiles();
    final save = await FileSaveService.load(FakeFileStore());
    expect(isStageOpen(stages, 0, save), isTrue);
    expect(isStageOpen(stages, 1, save), isFalse);

    for (final level in stages[0].levels.skip(1)) {
      await save.recordLevel(level.id, stars: 3, moves: 1, time: Duration.zero);
    }
    expect(stages[0].finishedLevels(save), 19);
    expect(isStageOpen(stages, 1, save), isFalse);

    await save.recordLevel(
      stages[0].levels.first.id,
      stars: 1,
      moves: 1,
      time: Duration.zero,
    );
    expect(stages[0].isFinished(save), isTrue);
    expect(isStageOpen(stages, 1, save), isTrue);
  });

  test('Stage 3 opens when Stage 2 is finished and Journey has 90 '
      'stars', () async {
    final stages = await stagesFromFiles();
    final save = await FileSaveService.load(FakeFileStore());
    await starAll(save, stages[0]);
    await starAll(save, stages[1]);
    // 50 Levels with 1 star each.
    expect(journeyStars(stages, save), 50);
    expect(isStageOpen(stages, 2, save), isFalse);

    // Stars outside Journey do not count.
    await save.recordLevel(
      'daily_2026_12_13',
      stars: 3,
      moves: 1,
      time: Duration.zero,
    );
    expect(journeyStars(stages, save), 50);

    await starAll(save, stages[0], stars: 3);
    expect(journeyStars(stages, save), 90);
    expect(isStageOpen(stages, 2, save), isTrue);
  });

  test('90 stars do not open Stage 3 before Stage 2 is finished', () async {
    final stages = await stagesFromFiles();
    final save = await FileSaveService.load(FakeFileStore());
    await starAll(save, stages[0], stars: 3);
    await starAll(save, stages[2], stars: 3);
    expect(journeyStars(stages, save), greaterThanOrEqualTo(90));
    expect(isStageOpen(stages, 2, save), isFalse);
  });

  test('Stage 1 has 20 Levels at 3x3, each starting its own Puzzle', () {
    final levels = parseLevels(File(stage1Asset).readAsStringSync());
    expect(levels, hasLength(20));
    expect(levels.map((level) => level.id).toSet(), hasLength(20));
    expect(levels.every((level) => level.size == 3), isTrue);

    final first = levels.first;
    expect(first.id, 'journey_1_01');
    expect(first.par, 15);
    expect(
      first.start().board.tiles,
      shuffle(size: 3, seed: 701765975, shuffleMoves: 15).tiles,
    );
  });

  test('4x4 and 5x5 Levels give stars by their own multiples of Par', () {
    Level level(int size) => Level(
      id: 'x',
      imageId: 'x',
      size: size,
      seed: 1,
      shuffleMoves: 100,
      par: 100,
    );
    expect(level(4).starsFor(250), 3);
    expect(level(4).starsFor(251), 2);
    expect(level(4).starsFor(400), 2);
    expect(level(4).starsFor(401), 1);
    expect(level(5).starsFor(150), 3);
    expect(level(5).starsFor(151), 2);
    expect(level(5).starsFor(250), 2);
    expect(level(5).starsFor(251), 1);
  });

  test('a 3x3 Level gives 3 stars up to 2 times Par, 2 stars up to 3 times '
      'Par, and 1 star for solving', () {
    const level = Level(
      id: 'x',
      imageId: 'x',
      size: 3,
      seed: 1,
      shuffleMoves: 15,
      par: 15,
    );
    expect(level.starsFor(15), 3);
    expect(level.starsFor(30), 3);
    expect(level.starsFor(31), 2);
    expect(level.starsFor(45), 2);
    expect(level.starsFor(46), 1);
    expect(level.starsFor(900), 1);
  });
}
