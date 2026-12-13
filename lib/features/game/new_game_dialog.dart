import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/widgets/raised_button.dart';
import '../../l10n/app_localizations.dart';

/// Asks before a new Game replaces the unfinished one of its Mode.
Future<bool> confirmNewGame(BuildContext context) async {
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
            Text(
              l10n.newGameTitle,
              style: AppText.heading,
              textAlign: TextAlign.center,
            ),
            Text(
              l10n.newGameBody,
              style: AppText.caption,
              textAlign: TextAlign.center,
            ),
            Row(
              spacing: AppSpace.s3,
              children: [
                Expanded(
                  child: RaisedButton(
                    label: l10n.cancel,
                    onPressed: () => Navigator.pop(context, false),
                  ),
                ),
                Expanded(
                  child: RaisedButton(
                    label: l10n.newGame,
                    variant: RaisedButtonVariant.primary,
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
