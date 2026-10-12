import 'package:nylo_framework/nylo_framework.dart';

/* Localization
|--------------------------------------------------------------------------
| Manage your Flutter application's localization.
| Learn more: https://nylo.dev/docs/7.x/localization
| -------------------------------------------------------------------------
| You can access these config values throughout your app using:
| `LocalizationConfig.languageCode`, `LocalizationConfig.localeType`, etc.
|-------------------------------------------------------------------------- */

final class LocalizationConfig {

  /* languageCode
  | -------------------------------------------------------------------------
  | Define the language code you want to use. E.g. en, es, ar.
  | The language code should match the name of the file i.e /lang/es.json
  | Note: `.env` ships DEFAULT_LOCALE=null so the locale can come from the
  | WooSignal app config instead (see app/providers/woosignal_provider.dart),
  | hence the `?? "en"` fallback.
  |-------------------------------------------------------------------------- */
  static final String languageCode =
      getEnv('DEFAULT_LOCALE', defaultValue: "en") ?? "en";

  /* localeType
  | -------------------------------------------------------------------------
  | Define if you want the application to read the locale from the users
  | device settings or as you've defined in the [languageCode].
  |-------------------------------------------------------------------------- */
  static const LocaleType localeType = LocaleType.asDefined; // device, asDefined

  /* assetsDirectory
  | -------------------------------------------------------------------------
  | Asset directory for your languages.
  |-------------------------------------------------------------------------- */
  static const String assetsDirectory = 'lang/';

  // Supported locales in the application
  static const List<Locale> supportedLocales = [
    Locale('en', 'US'),
  ];

  // Fallback language code if a translation is missing
  static const String fallbackLanguageCode = 'en';

  // List of language codes that use right-to-left text direction
  static const List<String> rtlLanguages = ['ar', 'he', 'fa', 'ur'];

  // Check if a language code uses right-to-left text direction
  static bool isRtl(String languageCode) => rtlLanguages.contains(languageCode);

  // Enable debug mode for missing translation keys
  static final bool debugMissingKeys =
      getEnv('DEBUG_TRANSLATIONS', defaultValue: 'false') == 'true';
}
