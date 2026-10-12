import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:flutter_app/config/storage_keys.dart';
import 'package:flutter_app/resources/pages/dashboard_page.dart';
import 'package:flutter_app/resources/pages/landing_page.dart';
import 'package:flutter_app/resources/pages/login_page.dart';
import 'package:flutter_app/resources/pages/register_page.dart';
import 'harness.dart';

/// Example tests for WooGym.
///
/// Run every test:      flutter test
/// Run just this file:  flutter test test/example_test.dart
///
/// `lib/bootstrap/env.g.dart` is gitignored, so run
/// `dart run nylo_framework:main make:env` before `flutter test` on a fresh
/// clone or the import above will not resolve.
///
/// Documentation: https://nylo.dev/docs/7.x/testing
void main() {
  // Sets up the test bindings, mocks the platform channels and stops
  // google_fonts from reaching the network.
  NyTest.init();

  nySetUpAll(() async {
    // Registers the encrypted env, blocks the network (any NyApiService request
    // resolves from a mock instead) and boots the providers a test machine can
    // run. The WooSignal `getApp()` call is kept out of the suite entirely by
    // not booting WoosignalProvider - see test/test_providers.dart.
    await bootTestApp();
  });

  nyGroup('Environment', () {
    nyTest('runs in test mode', () async {
      expectTestMode();
    });

    nyTest('reads the encrypted env', () async {
      expectEnvSet('APP_NAME');
      expectEnvSet('APP_ENV');
      // Renamed from APP_KEY in the Nylo 7 migration: Nylo reserves APP_KEY for
      // env encryption. Set yours from https://woosignal.com/dashboard.
      expectEnvSet('WOOSIGNAL_APP_KEY');
    });
  });

  nyGroup('Routes', () {
    nyTest('the screens the app navigates to are registered', () async {
      expectRoutesExist([
        LandingPage.path.$1,
        LoginPage.path.$1,
        RegisterPage.path.$1,
        DashboardPage.path.$1,
      ]);
    });
  });

  nyGroup('Storage keys', () {
    nyTest('the keys synced on boot keep their stored names', () async {
      // These strings are what customers' installed apps already hold, so they
      // must not drift.
      expect(StorageKeysConfig.authUser, 'DEFAULT_SP_USER');
      expect(StorageKeysConfig.cart, 'CART_SESSION');
      expect(StorageKeysConfig.userType, 'USER_TYPE');
    });
  });

  nyGroup('Backpack', () {
    nyTest('can be seeded with test data', () async {
      NyTest.seedBackpack({StorageKeysConfig.userType: 'user'});

      expectBackpackContains(StorageKeysConfig.userType, value: 'user');
    });
  });
}
