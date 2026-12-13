import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../tool/generate_levels.dart';

void main() {
  final levels = stage1Levels();

  test('Stage 1 has 20 3x3 Levels with shuffleMoves rising from 15 to 60', () {
    expect(levels, hasLength(20));
    expect(levels.map((l) => l['id']).toSet(), hasLength(20));
    expect(levels.every((l) => l['size'] == 3), isTrue);

    final moves = [for (final l in levels) l['shuffleMoves'] as int];
    expect(moves.first, 15);
    expect(moves.last, 60);
    for (var i = 1; i < moves.length; i++) {
      expect(moves[i], greaterThan(moves[i - 1]));
    }
  });

  test('every Level has the six fields', () {
    for (final level in levels) {
      expect(level.keys, [
        'id',
        'imageId',
        'size',
        'seed',
        'shuffleMoves',
        'par',
      ]);
    }
  });

  test('the Shuffle keeps every seed, so Journey never reseeds', () {
    for (final level in levels) {
      expect(
        shuffleKeepsSeed(
          size: 3,
          seed: level['seed'] as int,
          shuffleMoves: level['shuffleMoves'] as int,
        ),
        isTrue,
        reason: '${level['id']}',
      );
    }
  });

  test('Par fits between the Manhattan distance and the Shuffle length', () {
    for (final level in levels) {
      final shuffleMoves = level['shuffleMoves'] as int;
      final par = level['par'] as int;
      final board = shuffle(
        size: 3,
        seed: level['seed'] as int,
        shuffleMoves: shuffleMoves,
      );
      expect(par, greaterThanOrEqualTo(board.manhattanDistance));
      expect(par, lessThanOrEqualTo(shuffleMoves));
      expect(par.isEven, shuffleMoves.isEven, reason: '${level['id']}');
    }
  });

  test('two runs give identical output', () {
    expect(stage1Json(), stage1Json());
  });

  test('the checked-in Stage 1 file is what the tool writes', () {
    expect(
      jsonDecode(File(stage1Path).readAsStringSync()),
      jsonDecode(stage1Json()),
    );
  });
}
