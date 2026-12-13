import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' show min;

import 'package:puzzle_core/puzzle_core.dart';

const stage1Path = 'assets/levels/stage_1.json';
const stage2Path = 'assets/levels/stage_2.json';
const stage3Path = 'assets/levels/stage_3.json';

/// Stage 1 of Journey: 20 Levels at 3x3 whose Shuffle length rises from 15 to
/// 60 Moves in even steps. Each seed is one the Shuffle keeps, and Par is the
/// length of a shortest solution.
List<Map<String, Object>> stage1Levels() => [
  for (var i = 0; i < 20; i++)
    _level(
      stage: 1,
      size: 3,
      number: i + 1,
      image: i + 1,
      shuffleMoves: _risingMoves(i, count: 20, first: 15, last: 60),
    ),
];

/// Stage 2 of Journey: 30 Levels at 4x4 whose Shuffle length rises from 40 to
/// 200 Moves in even steps. They show the 20 images Stage 1 leaves out, then
/// its first 10 again.
///
/// Par is the length of a shortest solution. When finding one takes longer
/// than [timeLimit], the Level's id goes to [onGaveUp] and its Par is its
/// Shuffle length, which undoing the Shuffle always meets.
List<Map<String, Object>> stage2Levels({
  Duration timeLimit = const Duration(minutes: 1),
  void Function(String id)? onGaveUp,
}) => [
  for (var i = 0; i < 30; i++)
    _level(
      stage: 2,
      size: 4,
      number: i + 1,
      image: (i + 20) % 40 + 1,
      shuffleMoves: _risingMoves(i, count: 30, first: 40, last: 200),
      timeLimit: timeLimit,
      onGaveUp: onGaveUp,
    ),
];

/// Stage 3 of Journey: 30 Levels at 5x5 whose Shuffle length rises from 100
/// to 400 Moves in even steps. They show the 30 images shown once so far.
///
/// Par is the shorter of the row-by-row solution and the Shuffle length,
/// which undoing the Shuffle always meets.
List<Map<String, Object>> stage3Levels() => [
  for (var i = 0; i < 30; i++)
    _level(
      stage: 3,
      size: 5,
      number: i + 1,
      image: i + 11,
      shuffleMoves: _risingMoves(i, count: 30, first: 100, last: 400),
    ),
];

/// The Shuffle length of Level [index] of [count], rounded to the nearest
/// Move on the even climb from [first] to [last].
int _risingMoves(
  int index, {
  required int count,
  required int first,
  required int last,
}) => first + ((last - first) * index + (count - 1) ~/ 2) ~/ (count - 1);

Map<String, Object> _level({
  required int stage,
  required int size,
  required int number,
  required int image,
  required int shuffleMoves,
  Duration? timeLimit,
  void Function(String id)? onGaveUp,
}) {
  final id = 'journey_${stage}_${_twoDigits(number)}';
  var seed = fnv1a32('journey:$stage:$number');
  while (!shuffleKeepsSeed(
    size: size,
    seed: seed,
    shuffleMoves: shuffleMoves,
  )) {
    seed = (seed + 1) & 0xFFFFFFFF;
  }
  final board = shuffle(size: size, seed: seed, shuffleMoves: shuffleMoves);
  int par;
  if (size > 4) {
    par = min(solveRowByRow(board)!.length, shuffleMoves);
  } else {
    try {
      par = solveOptimal(board, timeLimit: timeLimit)!.length;
    } on TimeoutException {
      par = shuffleMoves;
      onGaveUp?.call(id);
    }
  }
  return {
    'id': id,
    'imageId': 'journey_${_twoDigits(image)}',
    'size': size,
    'seed': seed,
    'shuffleMoves': shuffleMoves,
    'par': par,
  };
}

String _twoDigits(int number) => number.toString().padLeft(2, '0');

String _json(List<Map<String, Object>> levels) =>
    '${const JsonEncoder.withIndent('  ').convert(levels)}\n';

String stage1Json() => _json(stage1Levels());

String stage3Json() => _json(stage3Levels());

void _write(String path, List<Map<String, Object>> levels) {
  File(path)
    ..createSync(recursive: true)
    ..writeAsStringSync(_json(levels));
  stdout.writeln('Wrote $path');
}

void main() {
  _write(stage1Path, stage1Levels());
  _write(
    stage2Path,
    stage2Levels(
      onGaveUp: (id) {
        stderr.writeln('Solver gave up on $id: its Par is its Shuffle length');
        exitCode = 1;
      },
    ),
  );
  _write(stage3Path, stage3Levels());
}
