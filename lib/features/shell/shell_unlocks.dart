import 'shell_style.dart';

const dotsJourneyStars = 30;
const stripesStreakDays = 7;
const wavesPhotos = 5;

/// The shells the player has earned by playing. Yellow is always
/// theirs. Transparent is also bought with the Full Version, which does not
/// pass through here.
Set<ShellStyle> earnedShells({
  required int journeyStars,
  required bool stage1Finished,
  required bool stage2Finished,
  required int longestStreak,
  required int photosSolved,
}) => {
  ShellStyle.yellow,
  if (journeyStars >= dotsJourneyStars) ShellStyle.dots,
  if (longestStreak >= stripesStreakDays) ShellStyle.stripes,
  if (stage1Finished) ShellStyle.checks,
  if (photosSolved >= wavesPhotos) ShellStyle.waves,
  if (stage2Finished) ShellStyle.transparent,
};
