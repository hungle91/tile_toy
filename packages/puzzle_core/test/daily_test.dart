import 'package:puzzle_core/puzzle_core.dart';
import 'package:test/test.dart';

void main() {
  test('the Daily Puzzle is 4x4 on weekdays, with more Shuffle on Friday, '
      'and 5x5 at the weekend', () {
    // 2026-12-14 is a Monday.
    for (var day = 14; day <= 17; day++) {
      final game = startDailyGame(DateTime(2026, 12, day));
      expect((game.size, game.shuffleMoves), (4, 100));
    }
    final friday = startDailyGame(DateTime(2026, 12, 18));
    expect((friday.size, friday.shuffleMoves), (4, 200));
    for (final day in [19, 20]) {
      final game = startDailyGame(DateTime(2026, 12, day));
      expect((game.size, game.shuffleMoves), (5, 200));
    }
  });

  test('the time of day does not change the Daily Puzzle', () {
    expect(
      startDailyGame(DateTime(2026, 12, 13, 23, 59)).board.tiles,
      startDailyGame(DateTime(2026, 12, 13)).board.tiles,
    );
    expect(startDailyGame(DateTime(2026, 12, 13)).seed, 117431977);
  });

  // The shuffleMoves per weekday are not frozen until 1.0 ships. Until then
  // these boards may change with them; after that, see docs/adr/0001.
  test('golden starting boards of a few dates', () {
    List<int> tiles(int day) =>
        startDailyGame(DateTime(2026, 12, day)).board.tiles;
    expect(tiles(14), [4, 5, 3, 7, 11, 2, 6, 9, 13, 14, 0, 1, 8, 12, 10, 15]);
    expect(tiles(18), [9, 8, 1, 2, 7, 15, 10, 14, 5, 4, 6, 3, 13, 11, 12, 0]);
    expect(tiles(19), [
      ...[12, 15, 1, 11, 4, 3, 7, 0, 2, 9, 5, 17, 8],
      ...[6, 22, 10, 13, 21, 24, 14, 16, 20, 23, 19, 18],
    ]);
  });
}
