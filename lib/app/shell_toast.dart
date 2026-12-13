import 'package:material_ui/material_ui.dart';

import '../features/shell/shell_color.dart';
import '../features/shell/shell_names.dart';
import '../l10n/app_localizations.dart';
import 'theme/tokens.dart';

/// Tells the player [color] is unlocked. False when the app is not up yet.
bool showShellToast(GlobalKey<ScaffoldMessengerState> key, ShellColor color) {
  final messenger = key.currentState;
  if (messenger == null) return false;
  final l10n = AppLocalizations.of(messenger.context)!;
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.text,
      shape: const StadiumBorder(),
      duration: const Duration(seconds: 3),
      content: Text(
        l10n.shellUnlocked(l10n.shellName(color)),
        style: AppText.label.copyWith(color: AppColors.card),
        textAlign: TextAlign.center,
      ),
    ),
  );
  return true;
}
