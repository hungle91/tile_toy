import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/features/shell/shell_style.dart';
import 'package:tile_toy/features/shell/shell_unlocks.dart';

void main() {
  Set<ShellStyle> earned({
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
    expect(earned(), {ShellStyle.yellow});
  });

  test('Polka dots come at 30 Journey stars', () {
    expect(earned(stars: 29), isNot(contains(ShellStyle.dots)));
    expect(earned(stars: 30), contains(ShellStyle.dots));
  });

  test('Stripes come at a 7-day Streak', () {
    expect(earned(streak: 6), isNot(contains(ShellStyle.stripes)));
    expect(earned(streak: 7), contains(ShellStyle.stripes));
  });

  test('Checks come with Stage 1 and Transparent with Stage 2', () {
    expect(earned(stage1: true), {ShellStyle.yellow, ShellStyle.checks});
    expect(earned(stage2: true), {ShellStyle.yellow, ShellStyle.transparent});
  });

  test('Waves come at 5 solved photos', () {
    expect(earned(photos: 4), isNot(contains(ShellStyle.waves)));
    expect(earned(photos: 5), contains(ShellStyle.waves));
  });

  test('every condition met earns all six', () {
    expect(
      earned(stars: 30, stage1: true, stage2: true, streak: 7, photos: 5),
      ShellStyle.values.toSet(),
    );
  });
}
