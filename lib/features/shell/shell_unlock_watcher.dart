import '../../core/progress/save_service.dart';
import '../journey/level.dart';
import 'shell_color.dart';
import 'shell_unlocks.dart';

/// Unlocks the shell colors the player earns and tells them once.
/// [announce] shows the news and returns whether it could; a color it could
/// not show stays unannounced for the next [check].
class ShellUnlockWatcher {
  ShellUnlockWatcher({
    required this.save,
    required this.stages,
    required this.announce,
  }) {
    save.addListener(check);
  }

  final SaveService save;
  final List<Stage> stages;
  final bool Function(ShellColor color) announce;

  bool _checking = false;

  void dispose() => save.removeListener(check);

  /// Unlocks every color now earned, then announces the new ones. Each unlock
  /// changes the save, which calls this again; that call does nothing.
  void check() {
    if (_checking) return;
    _checking = true;
    try {
      final earned = earnedShells(
        journeyStars: journeyStars(stages, save),
        stage1Finished: stages.isNotEmpty && stages[0].isFinished(save),
        stage2Finished: stages.length > 1 && stages[1].isFinished(save),
        longestStreak: save.longestStreak,
        photosSolved: save.solvedPhotoIds.length,
      );
      for (final color in ShellColor.values) {
        if (earned.contains(color)) save.unlockShell(color);
      }
      for (final color in ShellColor.values) {
        if (save.unannouncedShells.contains(color) && announce(color)) {
          save.markShellAnnounced(color);
        }
      }
    } finally {
      _checking = false;
    }
  }
}
