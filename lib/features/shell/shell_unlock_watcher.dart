import '../../core/progress/save_service.dart';
import '../journey/level.dart';
import 'shell_style.dart';
import 'shell_unlocks.dart';

/// Unlocks the shells the player earns and tells them once.
/// [announce] shows the news and returns whether it could; a shell it could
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
  final bool Function(ShellStyle style) announce;

  bool _checking = false;

  void dispose() => save.removeListener(check);

  /// Unlocks every shell now earned, then announces the new ones. Each unlock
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
      for (final style in ShellStyle.values) {
        if (earned.contains(style)) save.unlockShell(style);
      }
      for (final style in ShellStyle.values) {
        if (save.unannouncedShells.contains(style) && announce(style)) {
          save.markShellAnnounced(style);
        }
      }
    } finally {
      _checking = false;
    }
  }
}
