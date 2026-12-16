import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/monetization/ads_service.dart';
import '../../core/progress/save_service.dart';
import '../../core/progress/settings.dart';
import '../../core/widgets/app_card.dart';
import '../../l10n/app_localizations.dart';
import '../shell/shell_picker.dart';

/// Sound, haptics, tile numbers, shell scratches and language. Every change
/// is saved at once. Ad consent shows only where the consent SDK requires it.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.save, required this.ads});

  final SaveService save;
  final AdsService ads;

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
                            Text(l10n.shellColorTitle, style: AppText.heading),
                            ShellPicker(save: save),
                          ],
                        ),
                      ),
                    ),
                    AppCard(
                      child: RadioGroup<AppLanguage>(
                        groupValue: settings.language,
                        onChanged: (language) =>
                            update((s) => s.copyWith(language: language)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpace.s4,
                                vertical: AppSpace.s2,
                              ),
                              child: Text(
                                l10n.language,
                                style: AppText.heading,
                              ),
                            ),
                            for (final (language, label) in [
                              (AppLanguage.device, l10n.languageDevice),
                              (AppLanguage.vi, l10n.languageVi),
                              (AppLanguage.en, l10n.languageEn),
                            ])
                              RadioListTile<AppLanguage>(
                                value: language,
                                title: Text(label),
                              ),
                          ],
                        ),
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
                      child: ListTile(
                        title: Text(l10n.credits),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.go('/settings/credits'),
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
