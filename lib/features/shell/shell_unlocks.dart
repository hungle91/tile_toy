import 'shell_color.dart';

const pinkJourneyStars = 30;
const blueStreakDays = 7;
const orangePhotos = 5;

/// The shell colors the player has earned by playing. Yellow is always
/// theirs. Transparent is also bought with the Full Version, which does not
/// pass through here.
Set<ShellColor> earnedShells({
  required int journeyStars,
  required bool stage1Finished,
  required bool stage2Finished,
  required int longestStreak,
  required int photosSolved,
}) => {
  ShellColor.yellow,
  if (journeyStars >= pinkJourneyStars) ShellColor.pink,
  if (longestStreak >= blueStreakDays) ShellColor.blue,
  if (stage1Finished) ShellColor.green,
  if (photosSolved >= orangePhotos) ShellColor.orange,
  if (stage2Finished) ShellColor.transparent,
};
