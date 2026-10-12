import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:flutter_app/resources/pages/landing_page.dart';
import 'package:flutter_app/resources/widgets/buttons/partials/primary_button_widget.dart';
import 'fixtures.dart';
import 'harness.dart';

/// The landing page is the app's initial route, so it is the one screen every
/// customer sees before signing in.
///
/// `WoosignalProvider` is not booted here (see test/test_providers.dart), so
/// `AppHelper.instance.appConfig` is null - which is exactly the case the page
/// has to survive when the WooSignal boot call fails on a real device.
void main() {
  NyTest.init();

  // StoreLogo paints a NetworkImage. flutter_test answers every request with a
  // 400, which surfaces as a test failure, so serve a 1x1 transparent PNG.
  serveTransparentImages();

  nySetUpAll(() async {
    await bootTestApp();
  });

  nyTearDown(() {
    clearAppConfig();
  });

  nyGroup('LandingPage', () {
    nyWidgetTest('renders without an app config', (tester) async {
      await tester.pumpNyWidgetSimple(LandingPage());

      expect(find.byType(Scaffold), findsOneWidget);
    });

    nyWidgetTest('falls back to the WooGym name in the welcome copy',
        (tester) async {
      await tester.pumpNyWidgetSimple(LandingPage());

      expect(find.text('Welcome to WooGym'), findsOneWidget);
    });

    nyWidgetTest('uses the store name once the app config has arrived',
        (tester) async {
      seedAppConfig(app: appConfigFixture(appName: "Iron Works"));

      await tester.pumpNyWidgetSimple(LandingPage());

      expect(find.text('Welcome to Iron Works'), findsOneWidget);
    });

    nyWidgetTest('offers a way to sign in and to register', (tester) async {
      await tester.pumpNyWidgetSimple(LandingPage());

      expect(find.text('LOGIN'), findsOneWidget);
      expect(find.text('REGISTER'), findsOneWidget);
      expect(find.byType(PrimaryButton), findsNWidgets(2));
    });

    nyWidgetTest('invites the visitor to get started', (tester) async {
      await tester.pumpNyWidgetSimple(LandingPage());

      expect(find.text("Let's get started!"), findsOneWidget);
    });
  });
}
