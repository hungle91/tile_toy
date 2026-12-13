import 'game.dart';
import 'random.dart';

/// Board size and Shuffle length of the Daily Puzzle by weekday.
/// Provisional values: not frozen until 1.0 ships.
const dailyWeekday = (size: 4, shuffleMoves: 100);
const dailyFriday = (size: 4, shuffleMoves: 200);
const dailyWeekend = (size: 5, shuffleMoves: 200);

/// A new Game on the Daily Puzzle of the calendar date of [date].
Game startDailyGame(DateTime date) {
  final puzzle = switch (date.weekday) {
    DateTime.saturday || DateTime.sunday => dailyWeekend,
    DateTime.friday => dailyFriday,
    _ => dailyWeekday,
  };
  return Game.start(
    size: puzzle.size,
    seed: dailySeed(date),
    shuffleMoves: puzzle.shuffleMoves,
  );
}
