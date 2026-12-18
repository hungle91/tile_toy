import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme/tokens.dart';
import '../../core/monetization/ads_service.dart';
import '../../core/progress/save_service.dart';
import '../../core/progress/settings.dart';
import '../../core/widgets/app_card.dart';
import '../../l10n/app_localizations.dart';
import '../shell/shell_picker.dart';

/// Opens [uri] in an in-app browser view (Custom Tabs on Android, Safari view
/// on iOS), falling back to the browser. False when nothing could open it.
Future<bool> openInApp(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
  } on Exception {
    return false;
  }
}

/// The page of the website for [page], `privacy` or `terms`. The site, not
/// the app, maps [locale] to a translation and falls back to English, so
/// this URL keeps working as languages are added (README, Website).
Uri legalPageUrl(String page, Locale locale) => Uri.parse(
  'https://tiletoy.xocami.com/$page/?language=${locale.toLanguageTag()}',
);

/// Sound, haptics, tile numbers, shell scratches and language. Every change
/// is saved at once. Ad consent shows only where the consent SDK requires it.
/// The Privacy Policy and Terms of Use open inside the app.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.save,
    required this.ads,
    this.openLink = openInApp,
  });

  final SaveService save;
  final AdsService ads;
  final Future<bool> Function(Uri uri) openLink;

  Future<void> _open(BuildContext context, String page) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context)!.linkFailed;
    final uri = legalPageUrl(page, Localizations.localeOf(context));
    if (!await openLink(uri)) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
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
                      child: Column(
                        children: [
                          for (final (page, title) in [
                            ('privacy', l10n.privacyPolicy),
                            ('terms', l10n.termsOfUse),
                          ])
                            ListTile(
                              title: Text(title),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => _open(context, page),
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
