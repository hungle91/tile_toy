import 'package:material_ui/material_ui.dart';

import '../features/shell/shell_style.dart';
import '../features/shell/shell_names.dart';
import '../l10n/app_localizations.dart';
import 'theme/tokens.dart';

/// Tells the player [style] is unlocked. False when the app is not up yet.
bool showShellToast(GlobalKey<ScaffoldMessengerState> key, ShellStyle style) =>
    _showToast(key, (l10n) => l10n.shellUnlocked(l10n.shellName(style)));

/// Tells the player the Full Version is unlocked. False when the app is not
/// up yet.
bool showFullVersionToast(GlobalKey<ScaffoldMessengerState> key) =>
    _showToast(key, (l10n) => l10n.fullVersionUnlocked);

bool _showToast(
  GlobalKey<ScaffoldMessengerState> key,
  String Function(AppLocalizations l10n) text,
) {
  final messenger = key.currentState;
  if (messenger == null) return false;
  showToast(messenger, text(AppLocalizations.of(messenger.context)!));
  return true;
}

void showToast(ScaffoldMessengerState messenger, String text) {
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.text,
      shape: const StadiumBorder(),
      duration: const Duration(seconds: 3),
      content: Text(
        text,
        style: AppText.label.copyWith(color: AppColors.card),
        textAlign: TextAlign.center,
      ),
    ),
  );
}
