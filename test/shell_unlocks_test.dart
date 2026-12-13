import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/features/shell/shell_color.dart';
import 'package:tile_toy/features/shell/shell_unlocks.dart';

void main() {
  Set<ShellColor> earned({
    int stars = 0,
    bool stage1 = false,
    bool stage2 = false,
    int streak = 0,
    int photos = 0,
  }) => earnedShells(
    journeyStars: stars,
    stage1Finished: stage1,
    stage2Finished: stage2,
    longestStreak: streak,
    photosSolved: photos,
  );

  test('a new player has only Yellow', () {
    expect(earned(), {ShellColor.yellow});
  });

  test('Pink comes at 30 Journey stars', () {
    expect(earned(stars: 29), isNot(contains(ShellColor.pink)));
    expect(earned(stars: 30), contains(ShellColor.pink));
  });

  test('Blue comes at a 7-day Streak', () {
    expect(earned(streak: 6), isNot(contains(ShellColor.blue)));
    expect(earned(streak: 7), contains(ShellColor.blue));
  });

  test('Green comes with Stage 1 and Transparent with Stage 2', () {
    expect(earned(stage1: true), {ShellColor.yellow, ShellColor.green});
    expect(earned(stage2: true), {ShellColor.yellow, ShellColor.transparent});
  });

  test('Orange comes at 5 solved photos', () {
    expect(earned(photos: 4), isNot(contains(ShellColor.orange)));
    expect(earned(photos: 5), contains(ShellColor.orange));
  });

  test('every condition met earns all six', () {
    expect(
      earned(stars: 30, stage1: true, stage2: true, streak: 7, photos: 5),
      ShellColor.values.toSet(),
    );
  });
}
