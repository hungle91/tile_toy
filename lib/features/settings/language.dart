import 'package:material_ui/material_ui.dart';

import '../../core/progress/settings.dart';
import '../../l10n/app_localizations.dart';

/// The supported locale whose language tag is [language], or null to follow
/// the device.
Locale? localeOfLanguage(String language) => AppLocalizations.supportedLocales
    .where((locale) => locale.toLanguageTag() == language)
    .firstOrNull;

/// [language] itself when it names a supported locale, else
/// [Settings.deviceLanguage].
String knownLanguage(String language) =>
    localeOfLanguage(language)?.toLanguageTag() ?? Settings.deviceLanguage;

/// [locale]'s name in its own language.
String nativeName(Locale locale) => lookupAppLocalizations(locale).languageName;

/// What the Settings row and the language list call [language].
String languageLabel(AppLocalizations l10n, String language) {
  final locale = localeOfLanguage(language);
  return locale == null ? l10n.languageDevice : nativeName(locale);
}
