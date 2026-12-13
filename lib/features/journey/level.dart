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

/// Whether the Level at [index] can be played: the first one always, the
/// others once the Level before has a star.
bool isLevelOpen(List<Level> levels, int index, SaveService save) =>
    index == 0 || save.levelRecord(levels[index - 1].id) != null;
