import '../../l10n/app_localizations.dart';
import 'shell_color.dart';
import 'shell_unlocks.dart';

extension ShellNames on AppLocalizations {
  String shellName(ShellColor color) => switch (color) {
    ShellColor.yellow => shellYellow,
    ShellColor.pink => shellPink,
    ShellColor.blue => shellBlue,
    ShellColor.green => shellGreen,
    ShellColor.orange => shellOrange,
    ShellColor.transparent => shellTransparent,
  };

  /// How to earn [color], or null for Yellow, which every player has.
  String? shellCondition(ShellColor color) => switch (color) {
    ShellColor.yellow => null,
    ShellColor.pink => shellUnlockPink(pinkJourneyStars),
    ShellColor.blue => shellUnlockBlue(blueStreakDays),
    ShellColor.green => shellUnlockGreen,
    ShellColor.orange => shellUnlockOrange(orangePhotos),
    ShellColor.transparent => shellUnlockTransparent,
  };
}
