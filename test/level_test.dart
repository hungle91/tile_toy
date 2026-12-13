import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:tile_toy/features/journey/level.dart';

void main() {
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
