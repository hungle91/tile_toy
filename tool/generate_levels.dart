import 'dart:convert';
import 'dart:io';

import 'package:puzzle_core/puzzle_core.dart';

const stage1Path = 'assets/levels/stage_1.json';

/// Stage 1 of Journey: 20 Levels at 3x3 whose Shuffle length rises from 15 to
/// 60 Moves in even steps. Each seed is one the Shuffle keeps, and Par is the
/// length of a shortest solution.
List<Map<String, Object>> stage1Levels() => [
  for (var i = 0; i < 20; i++) _level(i + 1, 15 + (45 * i + 9) ~/ 19),
];

Map<String, Object> _level(int number, int shuffleMoves) {
  const size = 3;
  final name = number.toString().padLeft(2, '0');
  var seed = fnv1a32('journey:1:$number');
  while (!shuffleKeepsSeed(
    size: size,
    seed: seed,
    shuffleMoves: shuffleMoves,
  )) {
    seed = (seed + 1) & 0xFFFFFFFF;
  }
  final board = shuffle(size: size, seed: seed, shuffleMoves: shuffleMoves);
  return {
    'id': 'journey_1_$name',
    'imageId': 'journey_$name',
    'size': size,
    'seed': seed,
    'shuffleMoves': shuffleMoves,
    'par': solveOptimal(board)!.length,
  };
}

String stage1Json() =>
    '${const JsonEncoder.withIndent('  ').convert(stage1Levels())}\n';

void main() {
  File(stage1Path)
    ..createSync(recursive: true)
    ..writeAsStringSync(stage1Json());
  stdout.writeln('Wrote $stage1Path');
}
