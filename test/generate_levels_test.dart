import 'dart:convert';
import 'dart:io';
import 'dart:math' show min;

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../tool/generate_levels.dart';

BoardState boardOf(Map<String, Object?> level) => shuffle(
  size: level['size'] as int,
  seed: level['seed'] as int,
  shuffleMoves: level['shuffleMoves'] as int,
);

void expectStage(
  List<Map<String, Object>> levels, {
  required int count,
  required int size,
  required int firstShuffleMoves,
  required int lastShuffleMoves,
}) {
  expect(levels, hasLength(count));
  expect(levels.map((l) => l['id']).toSet(), hasLength(count));
  expect(levels.every((l) => l['size'] == size), isTrue);

  final moves = [for (final l in levels) l['shuffleMoves'] as int];
  expect(moves.first, firstShuffleMoves);
  expect(moves.last, lastShuffleMoves);
  for (var i = 1; i < moves.length; i++) {
    expect(moves[i], greaterThan(moves[i - 1]));
  }
}

void expectParFits(Iterable<Map<String, Object?>> levels) {
  for (final level in levels) {
    final shuffleMoves = level['shuffleMoves'] as int;
    final par = level['par'] as int;
    expect(par, greaterThanOrEqualTo(boardOf(level).manhattanDistance));
    expect(par, lessThanOrEqualTo(shuffleMoves));
    expect(par.isEven, shuffleMoves.isEven, reason: '${level['id']}');
  }
}

void main() {
  final stage1 = stage1Levels();

  // With no time to solve, Stage 2 comes back at once.
  final gaveUp = <String>[];
  final stage2 = stage2Levels(timeLimit: Duration.zero, onGaveUp: gaveUp.add);
  final stage2File = [
    for (final level in jsonDecode(File(stage2Path).readAsStringSync()) as List)
      (level as Map).cast<String, Object>(),
  ];

  final stage3 = stage3Levels();
  final allLevels = [...stage1, ...stage2, ...stage3];

  test('Stage 1 has 20 3x3 Levels with shuffleMoves rising from 15 to 60', () {
    expectStage(
      stage1,
      count: 20,
      size: 3,
      firstShuffleMoves: 15,
      lastShuffleMoves: 60,
    );
  });

  test('Stage 2 has 30 4x4 Levels with shuffleMoves rising from 40 to 200', () {
    expectStage(
      stage2,
      count: 30,
      size: 4,
      firstShuffleMoves: 40,
      lastShuffleMoves: 200,
    );
  });

  test('Stage 3 has 30 5x5 Levels with shuffleMoves rising from 100 to '
      '400', () {
    expectStage(
      stage3,
      count: 30,
      size: 5,
      firstShuffleMoves: 100,
      lastShuffleMoves: 400,
    );
  });

  test('every Level has the six fields', () {
    for (final level in allLevels) {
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

  test('Stage 2 shows the 20 images Stage 1 leaves out and 10 it has', () {
    final first = {for (final level in stage1) level['imageId']};
    final second = {for (final level in stage2) level['imageId']};
    expect(first, hasLength(20));
    expect(second, hasLength(30));
    expect(first.union(second), hasLength(40));
  });

  test('Stage 3 shows the 30 images shown once before, so each of the 40 '
      'is shown twice', () {
    final shown = <Object?, int>{};
    for (final level in allLevels) {
      shown.update(level['imageId'], (times) => times + 1, ifAbsent: () => 1);
    }
    expect(shown, hasLength(40));
    expect(shown.values, everyElement(2));
  });

  test('the Shuffle keeps every seed, so Journey never reseeds', () {
    for (final level in allLevels) {
      expect(
        shuffleKeepsSeed(
          size: level['size'] as int,
          seed: level['seed'] as int,
          shuffleMoves: level['shuffleMoves'] as int,
        ),
        isTrue,
        reason: '${level['id']}',
      );
    }
  });

  test('Par fits between the Manhattan distance and the Shuffle length', () {
    expectParFits(stage1);
    expectParFits(stage2File);
    expectParFits(stage3);
  });

  test('Par of a Stage 3 Level is the shorter of the row-by-row solution '
      'and the Shuffle', () {
    for (final level in stage3) {
      expect(
        level['par'],
        min(
          solveRowByRow(boardOf(level))!.length,
          level['shuffleMoves'] as int,
        ),
        reason: '${level['id']}',
      );
    }
    // Both happen: some short Shuffles beat the solver, long ones do not.
    expect(
      stage3.any((level) => level['par'] == level['shuffleMoves']),
      isTrue,
    );
    expect(stage3.last['par'], lessThan(stage3.last['shuffleMoves'] as int));
  });

  test('a Level the solver gives up on is reported and takes its Shuffle '
      'length as Par', () {
    expect(gaveUp, [for (final level in stage2) level['id']]);
    for (final level in stage2) {
      expect(level['par'], level['shuffleMoves']);
    }
  });

  test('two runs give identical output', () {
    expect(stage1Json(), stage1Json());
    expect(stage3Json(), stage3Json());
  });

  test('the checked-in Stage 1 file is what the tool writes', () {
    expect(
      jsonDecode(File(stage1Path).readAsStringSync()),
      jsonDecode(stage1Json()),
    );
  });

  test('the checked-in Stage 3 file is what the tool writes', () {
    expect(
      jsonDecode(File(stage3Path).readAsStringSync()),
      jsonDecode(stage3Json()),
    );
  });

  test('the checked-in Stage 2 file has the Levels the tool makes', () {
    expect(
      [for (final level in stage2File) Map.of(level)..remove('par')],
      [for (final level in stage2) Map.of(level)..remove('par')],
    );
  });

  // The whole Stage takes seconds to solve, so only the shorter Shuffles are
  // solved again here.
  test('Par of the first 15 Stage 2 Levels is a shortest solution', () {
    for (final level in stage2File.take(15)) {
      expect(
        level['par'],
        solveOptimal(boardOf(level))!.length,
        reason: '${level['id']}',
      );
    }
  });
}
