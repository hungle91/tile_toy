import '../../l10n/app_localizations.dart';
import 'shell_style.dart';
import 'shell_unlocks.dart';

extension ShellNames on AppLocalizations {
  String shellName(ShellStyle style) => switch (style) {
    ShellStyle.yellow => shellYellow,
    ShellStyle.dots => shellDots,
    ShellStyle.stripes => shellStripes,
    ShellStyle.checks => shellChecks,
    ShellStyle.waves => shellWaves,
    ShellStyle.transparent => shellTransparent,
  };

  /// How to earn [style], or null for Yellow, which every player has.
  String? shellCondition(ShellStyle style) => switch (style) {
    ShellStyle.yellow => null,
    ShellStyle.dots => shellUnlockDots(dotsJourneyStars),
    ShellStyle.stripes => shellUnlockStripes(stripesStreakDays),
    ShellStyle.checks => shellUnlockChecks,
    ShellStyle.waves => shellUnlockWaves(wavesPhotos),
    ShellStyle.transparent => shellUnlockTransparent,
  };
}
