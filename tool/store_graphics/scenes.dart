import 'dart:ui' as ui;

import 'package:puzzle_core/puzzle_core.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/features/game/game_controller.dart';
import 'package:tile_toy/features/game/results_screen.dart';
import 'package:tile_toy/features/journey/level.dart';
import 'package:tile_toy/features/shell/shell_style.dart';

/// The moment every screenshot is taken: a Saturday evening, so the Daily
/// countdown and calendar look lived in.
final storeNow = DateTime(2026, 12, 19, 20, 2, 16);

/// One app screen in the store images: where to go and what the player has
/// done by then.
class Scene {
  const Scene(this.name, this.picture);

  /// Also the raw screenshot's file name.
  final String name;

  /// The picture the Quick play toy and Game show.
  final String picture;
}

/// In the order of the store images.
const scenes = [
  Scene('01-game-4x4', 'journey_33'),
  Scene('03-journey', 'quick_play'),
  Scene('04-daily', 'quick_play'),
  Scene('07-album', 'quick_play'),
  Scene('08-crop', 'quick_play'),
  Scene('05-results', 'quick_play'),
  Scene('06-toy-box', 'quick_play'),
  Scene('02-home', 'quick_play'),
];

/// Progress of someone who has played for a few weeks: Stage 1 and most of
/// Stage 2 starred, a 15-day Streak up to yesterday, a few shells won.
Future<void> seedProgress(SaveService save, List<Stage> stages) async {
  await save.finishFirstGame();
  for (final (s, stage) in stages.take(2).indexed) {
    for (final (i, level) in stage.levels.indexed) {
      if (s == 1 && i >= 12) break;
      await save.recordLevel(
        level.id,
        stars: i % 7 == 6 ? 2 : 3,
        moves: level.par + i % 3,
        time: Duration(seconds: 20 + i * 3),
      );
    }
  }
  for (var day = 4; day <= 18; day++) {
    await save.recordDaily(
      dateKey(DateTime(2026, 12, day)),
      moves: 40 + day,
      time: Duration(seconds: 60 + day * 4),
    );
  }
  for (final style in [ShellStyle.dots, ShellStyle.stripes, ShellStyle.checks]) {
    await save.unlockShell(style);
    await save.markShellAnnounced(style);
  }
}

/// A 4x4 Game partway through, as if the player had been at it a while.
Game gameInProgress() {
  final game = startGame(4, seed: 20261219);
  // Slides that move tiles toward home, so a few rows already look right.
  for (var i = 0; i < 6; i++) {
    final board = game.board;
    final best = List.generate(board.tiles.length, (c) => c)
        .where(board.canSlide)
        .reduce((a, b) => _gain(board, a) >= _gain(board, b) ? a : b);
    game.slide(best);
  }
  game.elapsed = const Duration(seconds: 48);
  return game;
}

int _gain(BoardState board, int cell) {
  final copy = board.copy()..slide(cell);
  return board.manhattanDistance - copy.manhattanDistance;
}

GameResult resultOf(Level level, ui.Image image) => GameResult(
  size: level.size,
  moves: level.par + 2,
  elapsed: const Duration(seconds: 24),
  image: image,
  mode: Mode.journey,
  level: level,
  stars: 3,
);
