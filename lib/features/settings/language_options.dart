import 'dart:ui';

import '../../core/l10n/locale_codes.dart';

/// One app language as the website lists it (`src/lib/locale.ts`
/// `LOCALE_CONFIG`: native name and flag; here the flag's country code, drawn
/// with `CountryFlagIcon`), plus the short label the Home pill
/// shows (canvas: the code in capitals, `中文` for Chinese).
class AppLanguage {
  const AppLanguage({
    required this.code,
    required this.name,
    required this.flagCountry,
    required this.shortLabel,
  });

  /// Flutter locale code (`zh`, not the site's `cn`).
  final String code;
  final String name;

  /// ISO country code of the flag the website shows for this language.
  final String flagCountry;
  final String shortLabel;

  Locale get locale => Locale(code);
}

const appLanguages = <AppLanguage>[
  AppLanguage(code: 'en', name: 'English', flagCountry: 'US', shortLabel: 'EN'),
  AppLanguage(code: 'zh', name: '中文', flagCountry: 'CN', shortLabel: '中文'),
  AppLanguage(code: 'ja', name: '日本語', flagCountry: 'JP', shortLabel: 'JA'),
  AppLanguage(code: 'ko', name: '한국어', flagCountry: 'KR', shortLabel: 'KO'),
  AppLanguage(code: 'es', name: 'Español', flagCountry: 'ES', shortLabel: 'ES'),
  AppLanguage(
    code: 'fr',
    name: 'Français',
    flagCountry: 'FR',
    shortLabel: 'FR',
  ),
  AppLanguage(code: 'de', name: 'Deutsch', flagCountry: 'DE', shortLabel: 'DE'),
  AppLanguage(
    code: 'pt',
    name: 'Português',
    flagCountry: 'PT',
    shortLabel: 'PT',
  ),
  AppLanguage(code: 'ru', name: 'Русский', flagCountry: 'RU', shortLabel: 'RU'),
  AppLanguage(code: 'pl', name: 'Polski', flagCountry: 'PL', shortLabel: 'PL'),
  AppLanguage(code: 'ar', name: 'العربية', flagCountry: 'SA', shortLabel: 'AR'),
  AppLanguage(
    code: 'it',
    name: 'Italiano',
    flagCountry: 'IT',
    shortLabel: 'IT',
  ),
];

/// The language entry for [locale]; English when unknown.
AppLanguage languageFor(Locale locale) => appLanguages.firstWhere(
  (language) => language.code == locale.languageCode,
  orElse: () => appLanguages.first,
);

/// Every supported locale code has an entry (guards the two lists drifting).
bool get appLanguagesCoverSupportedLocales =>
    appLanguages.map((l) => l.code).toList().toString() ==
    supportedLocaleCodes.toString();
