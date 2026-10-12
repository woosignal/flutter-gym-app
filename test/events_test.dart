import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';

import 'package:flutter_app/app/events/add_to_calendar_event.dart';
import 'package:flutter_app/app/events/add_to_cart_event.dart';
import 'package:flutter_app/app/events/logout_event.dart';
import 'package:flutter_app/app/models/cart.dart';
import 'package:flutter_app/app/models/user.dart';
import 'package:flutter_app/bootstrap/events.dart';
import 'package:flutter_app/config/storage_keys.dart';
import 'package:flutter_app/resources/pages/profile_page.dart';
import 'package:flutter_app/resources/pages/landing_page.dart';

import 'fixtures.dart';
import 'harness.dart';

/// Events are fired by type and looked up in a map. `nyEvent<T>()` guards that
/// lookup with an `assert` and then force-unwraps the entry - and asserts are
/// stripped from release builds, so a missing registration is a red screen in
/// debug and a thrown null in production.
void main() {
  NyTest.init();
  serveTransparentImages();

  nySetUpAll(() async {
    await bootTestApp();
  });

  nySetUp(() {
    seedAppConfig();
  });

  nyTearDown(() async {
    clearAppConfig();
    await resetCheckout();
  });

  nyGroup('Registration', () {
    nyTest('every event the app fires is registered', () async {
      expect(events.keys.toSet(),
          {LogoutEvent, AddToCartEvent, AddToCalendarEvent});
    });

    nyTest('the registry Nylo booted matches the app map', () async {
      Map<Type, NyEvent> booted = Backpack.instance.nylo().getEvents();

      expect(booted.containsKey(LogoutEvent), isTrue);
      expect(booted.containsKey(AddToCartEvent), isTrue);
      expect(booted.containsKey(AddToCalendarEvent), isTrue);
    });

    nyTest('each event carries a default listener', () async {
      for (MapEntry<Type, NyEvent> entry in events.entries) {
        expect(entry.value.listeners, isNotEmpty,
            reason: '${entry.key} has no listener, so firing it does nothing');
      }
    });
  });

  nyGroup('LogoutEvent', () {
    nyWidgetTest('signs the member out and empties everything they left behind',
        (tester) async {
      await Auth.authenticate(
          data: User.fromUserAuthResponse(userId: "42", token: "abc123"));
      await NyStorage.save(StorageKeysConfig.userType, 'admin',
          inBackpack: true);
      await Cart.getInstance.addToCart(cartLineItem: cartLineItemFixture());

      // The listener ends by routing to the initial route, so it needs a live
      // navigator. Profile is where the Logout button actually lives.
      await pumpAppAt(tester, ProfilePage.path.$1);
      await event<LogoutEvent>();
      await settleFrames(tester);

      expect(await Auth.isAuthenticated(), isFalse);
      expect(await StorageKeysConfig.userType.read(), isNull);
      expect(Backpack.instance.contains(StorageKeysConfig.userType), isFalse);
      // A cart left behind would follow the next member who signs in on this
      // device.
      expect(await Cart.getInstance.getCart(), isEmpty);
    });

    nyWidgetTest('takes the member back to the landing page', (tester) async {
      await Auth.authenticate(
          data: User.fromUserAuthResponse(userId: "42", token: "abc123"));

      await pumpAppAt(tester, ProfilePage.path.$1);
      await event<LogoutEvent>();
      await settleFrames(tester);

      expect(find.byType(LandingPage), findsOneWidget);
    });

    nyWidgetTest('is safe to fire when nobody is signed in', (tester) async {
      await pumpAppAt(tester, LandingPage.path.$1);

      await event<LogoutEvent>();
      await settleFrames(tester);

      expect(await Auth.isAuthenticated(), isFalse);
      expect(find.byType(LandingPage), findsOneWidget);
    });
  });
}
