import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../app/toast.dart';
import '../../core/monetization/ads_service.dart';
import '../../core/progress/save_service.dart';
import '../../core/progress/settings.dart';
import '../../core/reminders/reminders.dart';
import '../../core/widgets/app_card.dart';
import '../../l10n/app_localizations.dart';
import '../legal/legal_loader.dart';
import '../shell/shell_picker.dart';
import 'language.dart';

/// Sound, haptics, tile numbers, shell scratches, Reminders and language.
/// Every change is saved at once. Ad consent shows only where the consent SDK requires it.
/// The Privacy Policy and Terms of Use open inside the app.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.save,
    required this.ads,
    this.reminders,
  });

  final SaveService save;
  final AdsService ads;

  /// Null where the device schedules no Reminders; the switch is left out.
  final Reminders? reminders;

  Future<void> _setReminders(BuildContext context, bool on) async {
    final messenger = ScaffoldMessenger.of(context);
    final blocked = AppLocalizations.of(context)!.remindersBlocked;
    if (!on) return reminders!.turnOff();
    if (!await reminders!.turnOn()) {
      showToast(messenger, blocked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpace.s4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.contentMaxWidth,
            ),
            child: ListenableBuilder(
              listenable: Listenable.merge([save, ads.privacyOptionsRequired]),
              builder: (context, _) {
                final settings = save.settings;
                // Reads the latest settings, so two quick taps both count.
                void update(Settings Function(Settings) change) =>
                    save.saveSettings(change(save.settings));
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.s4,
                  children: [
                    Row(
                      spacing: AppSpace.s3,
                      children: [
                        AppIconButton(
                          icon: const Icon(Icons.arrow_back_rounded),
                          label: l10n.back,
                          onPressed: () => context.go('/'),
                        ),
                        Text(l10n.settings, style: AppText.title),
                      ],
                    ),
                    AppCard(
                      child: Column(
                        children: [
                          SwitchListTile(
                            title: Text(l10n.sound),
                            value: settings.sound,
                            onChanged: (on) =>
                                update((s) => s.copyWith(sound: on)),
                          ),
                          SwitchListTile(
                            title: Text(l10n.haptics),
                            value: settings.haptics,
                            onChanged: (on) =>
                                update((s) => s.copyWith(haptics: on)),
                          ),
                          SwitchListTile(
                            title: Text(l10n.tileNumbers),
                            subtitle: Text(
                              l10n.tileNumbersHint,
                              style: AppText.caption,
                            ),
                            value: settings.tileNumbers,
                            onChanged: (on) =>
                                update((s) => s.copyWith(tileNumbers: on)),
                          ),
                          SwitchListTile(
                            title: Text(l10n.shellScratches),
                            value: settings.scratches,
                            onChanged: (on) =>
                                update((s) => s.copyWith(scratches: on)),
                          ),
                          if (reminders != null)
                            SwitchListTile(
                              title: Text(l10n.reminders),
                              subtitle: Text(
                                l10n.remindersHint,
                                style: AppText.caption,
                              ),
                              value: settings.reminders,
                              onChanged: (on) => _setReminders(context, on),
                            ),
                        ],
                      ),
                    ),
                    AppCard(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpace.s4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: AppSpace.s3,
                          children: [
                            Text(l10n.shellStyleTitle, style: AppText.heading),
                            ShellPicker(save: save),
                          ],
                        ),
                      ),
                    ),
                    AppCard(
                      child: ListTile(
                        title: Text(l10n.language),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: AppSpace.s1,
                          children: [
                            Text(
                              languageLabel(l10n, settings.language),
                              style: AppText.label,
                            ),
                            const Icon(Icons.chevron_right_rounded),
                          ],
                        ),
                        onTap: () => context.go('/settings/language'),
                      ),
                    ),
                    if (ads.privacyOptionsRequired.value)
                      AppCard(
                        child: ListTile(
                          title: Text(l10n.adPrivacy),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: ads.showPrivacyOptions,
                        ),
                      ),
                    AppCard(
                      child: Column(
                        children: [
                          for (final (document, title) in [
                            (LegalDocument.privacy, l10n.privacyPolicy),
                            (LegalDocument.terms, l10n.termsOfUse),
                          ])
                            ListTile(
                              title: Text(title),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () =>
                                  context.go('/settings/${document.name}'),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
