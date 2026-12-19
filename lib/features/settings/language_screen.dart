import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/progress/save_service.dart';
import '../../core/progress/settings.dart';
import '../../core/widgets/app_card.dart';
import '../../l10n/app_localizations.dart';
import 'language.dart';

/// The languages to pick from: the device's, then every supported locale in
/// its own language. A choice is saved at once.
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key, required this.save});

  final SaveService save;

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
              listenable: save,
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.s4,
                children: [
                  Row(
                    spacing: AppSpace.s3,
                    children: [
                      AppIconButton(
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: l10n.back,
                        onPressed: () => context.go('/settings'),
                      ),
                      Text(l10n.language, style: AppText.title),
                    ],
                  ),
                  AppCard(
                    child: RadioGroup<String>(
                      groupValue: knownLanguage(save.settings.language),
                      onChanged: (language) => save.saveSettings(
                        save.settings.copyWith(language: language),
                      ),
                      child: Column(
                        children: [
                          RadioListTile<String>(
                            value: Settings.deviceLanguage,
                            title: Text(l10n.languageDevice),
                          ),
                          for (final locale
                              in AppLocalizations.supportedLocales)
                            RadioListTile<String>(
                              value: locale.toLanguageTag(),
                              title: Text(nativeName(locale)),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
