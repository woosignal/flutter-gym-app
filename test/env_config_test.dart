import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';

import 'package:flutter_app/bootstrap/env.g.dart';
import 'package:flutter_app/bootstrap/helpers.dart';
import 'package:flutter_app/config/app.dart';
import 'package:flutter_app/config/currency.dart';
import 'package:flutter_app/config/localization.dart';
import 'package:flutter_app/config/storage_keys.dart';
import 'package:flutter_app/bootstrap/enums/symbol_position_enums.dart';

import 'harness.dart';

/// The env and the config classes are the customer-facing surface of the app:
/// a customer edits `.env`, runs `make:env`, and everything below reads what
/// they typed.
///
/// `.env` ships placeholder values, so these tests assert the *contract* (the
/// key exists, the type is right, the default kicks in) rather than pinning a
/// value a customer is expected to change.
void main() {
  NyTest.init();

  nySetUpAll(() async {
    await bootTestApp();
  });

  nyGroup('Env.get', () {
    nyTest('exposes every key the .env declares', () async {
      expect(Env.keys, isNotEmpty);
      expect(Env.keys, contains('APP_NAME'));
      expect(Env.containsKey('APP_NAME'), isTrue);
      expect(Env.containsKey('NOPE'), isFalse);
    });

    nyTest('getEnv reads a value straight out of it', () async {
      // `getEnv` is the app-facing wrapper; it resolves through the getter the
      // suite registers in bootTestApp().
      expect(getEnv('APP_NAME'), Env.get('APP_NAME'));
      expect(getEnv('ASSET_PATH'), 'assets');
    });

    nyTest('Env.get returns the default for a key it does not hold', () async {
      expect(Env.get('NOT_IN_THE_ENV'), isNull);
      expect(Env.get('NOT_IN_THE_ENV', defaultValue: 42), 42);
    });

    nyTest('an unknown key is null, or the default when one is given',
        () async {
      expect(getEnv('THIS_KEY_DOES_NOT_EXIST'), isNull);
      expect(getEnv('THIS_KEY_DOES_NOT_EXIST', defaultValue: 'fallback'),
          'fallback');
    });

    nyTest('typed values survive the round trip', () async {
      // make:env preserves bools and `null` rather than stringifying them.
      expect(getEnv('APP_DEBUG'), isA<bool>());
      expect(getEnv('SHOW_SPLASH_SCREEN'), isFalse);
      expect(getEnv('DEFAULT_LOCALE'), isNull);
    });

    nyTest('APP_KEY is stripped out of the generated env', () async {
      // Nylo reserves APP_KEY to encrypt the file; make:env removes it from the
      // output so the key is never shipped inside the app bundle.
      expect(Env.containsKey('APP_KEY'), isFalse);
      expect(Env.keys, isNot(contains('APP_KEY')));
    });

    nyTest('the WooSignal key lives under its renamed key', () async {
      // Renamed from APP_KEY in the Nylo 7 migration because of the collision
      // above. Customers set it from https://woosignal.com/dashboard.
      expectEnvSet('WOOSIGNAL_APP_KEY');
      expect(getEnv('WOOSIGNAL_APP_KEY'), isA<String>());
    });

    nyTest('envVal falls back like getEnv does', () async {
      expect(envVal('APP_NAME'), getEnv('APP_NAME'));
      expect(envVal('DEFAULT_LOCALE', defaultValue: 'en'), 'en');
    });
  });

  nyGroup('AppConfig', () {
    nyTest('reads the app identity out of the env', () async {
      expect(AppConfig.appName, getEnv('APP_NAME'));
      expect(AppConfig.appName, isNotEmpty);
      expect(AppConfig.appUrl, getEnv('APP_URL'));
      expect(AppConfig.apiBaseUrl, getEnv('API_BASE_URL'));
    });

    nyTest('assetPath points at the bundled assets directory', () async {
      // Renamed from `public/` in the Nylo 7 migration; getAsset() resolves
      // against it.
      expect(AppConfig.assetPath, 'assets');
      expect(getAsset('json/default_shipping.json'),
          'assets/json/default_shipping.json');
    });

    nyTest('the environment is one of the two Nylo understands', () async {
      expect(AppConfig.environment, anyOf('developing', 'production'));
    });

    nyTest('version falls back when APP_VERSION is not set', () async {
      // The shipped .env has no APP_VERSION, so the default applies.
      expect(AppConfig.version, getEnv('APP_VERSION', defaultValue: '1.0.0'));
    });

    nyTest('the splash screen is off by default', () async {
      expect(AppConfig.showSplashScreen, isFalse);
    });
  });

  nyGroup('StorageKeysConfig', () {
    nyTest('keeps the exact key strings installed apps already hold', () async {
      // Changing any of these is a data migration: an updated app would stop
      // finding the user's session, cart and saved addresses.
      expect(StorageKeysConfig.authUser, 'DEFAULT_SP_USER');
      expect(StorageKeysConfig.cart, 'CART_SESSION');
      expect(StorageKeysConfig.customerBillingDetails, 'CS_BILLING_DETAILS');
      expect(StorageKeysConfig.customerShippingDetails, 'CS_SHIPPING_DETAILS');
      expect(StorageKeysConfig.userType, 'USER_TYPE');
    });

    nyTest('syncs all five keys into Backpack on boot', () async {
      List<dynamic> keys = await StorageKeysConfig.syncedOnBoot()();

      expect(keys, [
        'DEFAULT_SP_USER',
        'CART_SESSION',
        'CS_BILLING_DETAILS',
        'CS_SHIPPING_DETAILS',
        'USER_TYPE',
      ]);
    });
  });

  nyGroup('LocalizationConfig', () {
    nyTest('falls back to English when DEFAULT_LOCALE is null', () async {
      // .env ships DEFAULT_LOCALE=null so the WooSignal app config can pick the
      // locale instead (see app/providers/woosignal_provider.dart).
      expect(getEnv('DEFAULT_LOCALE'), isNull);
      expect(LocalizationConfig.languageCode, 'en');
      expect(LocalizationConfig.fallbackLanguageCode, 'en');
    });

    nyTest('reads translations from lang/', () async {
      expect(LocalizationConfig.assetsDirectory, 'lang/');
      expect(LocalizationConfig.localeType, LocaleType.asDefined);
    });

    nyTest('ships one supported locale', () async {
      expect(LocalizationConfig.supportedLocales, hasLength(1));
      expect(LocalizationConfig.supportedLocales.first.languageCode, 'en');
    });

    nyTest('knows which languages read right to left', () async {
      expect(LocalizationConfig.rtlLanguages, ['ar', 'he', 'fa', 'ur']);
      expect(LocalizationConfig.isRtl('ar'), isTrue);
      expect(LocalizationConfig.isRtl('en'), isFalse);
    });

    nyTest('missing key debugging is off unless asked for', () async {
      expect(LocalizationConfig.debugMissingKeys, isFalse);
    });
  });

  nyGroup('Gym configuration', () {
    nyTest('the gym contact details are set', () async {
      // dashboard_controller.dart hides the Call us / Email us rows when either
      // of these is null, so the shipped template has to populate both.
      expectEnvSet('GYM_PHONE_NUMBER');
      expectEnvSet('GYM_EMAIL_ADDRESS');
      expect(getEnv('GYM_EMAIL_ADDRESS'), contains('@'));
    });

    nyTest('the gym location is a launchable url', () async {
      expectEnvSet('GYM_LOCATION');
      expect(Uri.tryParse(getEnv('GYM_LOCATION')), isNotNull);
      expect(getEnv('GYM_LOCATION'), startsWith('http'));
    });

    nyTest('the landing page hero video is a bundled asset', () async {
      expectEnvSet('APP_HERO_VIDEO');
      expect(getEnv('APP_HERO_VIDEO'), endsWith('.mp4'));
    });

    nyTest('the class blurb is set', () async {
      expectEnvSet('GYM_TYPE_OF_CLASSES');
    });

    nyTest('the product placeholder image is a url', () async {
      expectEnvSet('PRODUCT_PLACEHOLDER_IMAGE');
      expect(getEnv('PRODUCT_PLACEHOLDER_IMAGE'), startsWith('http'));
    });
  });

  nyGroup('Currency configuration', () {
    nyTest('the symbol sits on the left by default', () async {
      // The currency itself comes from the WooSignal dashboard; only the symbol
      // position is a code level choice.
      expect(appCurrencySymbolPosition, SymbolPositionType.left);
    });
  });
}
