import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/widgets/raised_button.dart';
import '../../l10n/app_localizations.dart';

/// Asks before a new Game replaces the unfinished one of its Mode.
Future<bool> confirmNewGame(BuildContext context) {
  final l10n = AppLocalizations.of(context)!;
  return confirm(
    context,
    title: l10n.newGameTitle,
    body: l10n.newGameBody,
    action: l10n.newGame,
  );
}

/// Asks before [action] happens; true when the player confirms. A [danger]
/// action cannot be undone. [cancel] names the way out when it is not Cancel.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  String? cancel,
  bool danger = false,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => Dialog(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s3,
          children: [
            Text(title, style: AppText.heading, textAlign: TextAlign.center),
            Text(body, style: AppText.caption, textAlign: TextAlign.center),
            Row(
              spacing: AppSpace.s3,
              children: [
                Expanded(
                  child: RaisedButton(
                    label: cancel ?? l10n.cancel,
                    onPressed: () => Navigator.pop(context, false),
                  ),
                ),
                Expanded(
                  child: RaisedButton(
                    label: action,
                    variant: danger
                        ? RaisedButtonVariant.danger
                        : RaisedButtonVariant.primary,
                    onPressed: () => Navigator.pop(context, true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return confirmed ?? false;
}
