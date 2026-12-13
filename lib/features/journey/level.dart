import 'dart:convert';

import 'package:puzzle_core/puzzle_core.dart';

import '../../core/config.dart';
import '../../core/progress/save_service.dart';

/// A Puzzle of Journey with an id and a Par, as the level tool wrote it.
class Level {
  const Level({
    required this.id,
    required this.imageId,
    required this.size,
    required this.seed,
    required this.shuffleMoves,
    required this.par,
  });

  Level.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      imageId = json['imageId'] as String,
      size = json['size'] as int,
      seed = json['seed'] as int,
      shuffleMoves = json['shuffleMoves'] as int,
      par = json['par'] as int;

  final String id;
  final String imageId;
  final int size;
  final int seed;
  final int shuffleMoves;
  final int par;

  Game start() =>
      Game.start(size: size, seed: seed, shuffleMoves: shuffleMoves);

  /// The stars a Game solved in [moves] Moves earns: 1 for solving, 2 and 3
  /// for staying within a multiple of Par.
  int starsFor(int moves) {
    final multiples = AppConfig.starParMultiples[size]!;
    if (moves <= par * multiples.three) return 3;
    if (moves <= par * multiples.two) return 2;
    return 1;
  }
}

/// The Levels of one Stage, in play order, from its JSON file.
List<Level> parseLevels(String json) => [
  for (final level in jsonDecode(json) as List)
    Level.fromJson(level as Map<String, dynamic>),
];

const stage1Asset = 'assets/levels/stage_1.json';

/// A Stage of Journey: its Levels in play order, and the Journey stars it
/// needs besides a finished Stage before it.
class Stage {
  const Stage({
    required this.number,
    required this.levels,
    this.starsToOpen = 0,
  });

  final int number;
  final List<Level> levels;
  final int starsToOpen;

  int get size => levels.first.size;

  int finishedLevels(SaveService save) =>
      levels.where((level) => save.levelRecord(level.id) != null).length;

  /// Finished when every Level in it has at least 1 star.
  bool isFinished(SaveService save) => finishedLevels(save) == levels.length;
}

const _stageFiles = [
  (asset: stage1Asset, starsToOpen: 0),
  (asset: 'assets/levels/stage_2.json', starsToOpen: 0),
  (asset: 'assets/levels/stage_3.json', starsToOpen: 90),
];

/// The Stages of Journey, each read from its Level file by [read].
Future<List<Stage>> loadStages(Future<String> Function(String asset) read) =>
    Future.wait([
      for (final (i, file) in _stageFiles.indexed)
        read(file.asset).then(
          (json) => Stage(
            number: i + 1,
            levels: parseLevels(json),
            starsToOpen: file.starsToOpen,
          ),
        ),
    ]);

/// The stars of every Level of [stages]; stars from other Modes never count.
int journeyStars(List<Stage> stages, SaveService save) => stages.fold(
  0,
  (sum, stage) =>
      sum +
      stage.levels.fold(
        0,
        (sum, level) => sum + (save.levelRecord(level.id)?.stars ?? 0),
      ),
);

/// Whether the Stage at [index] can be played: the first one always, the
/// others once the Stage before is finished and Journey has enough stars.
bool isStageOpen(List<Stage> stages, int index, SaveService save) =>
    index == 0 ||
    (stages[index - 1].isFinished(save) &&
        journeyStars(stages, save) >= stages[index].starsToOpen);

/// Whether the Level at [index] can be played: the first one always, the
/// others once the Level before has a star.
bool isLevelOpen(List<Level> levels, int index, SaveService save) =>
    index == 0 || save.levelRecord(levels[index - 1].id) != null;
