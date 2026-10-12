import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:woosignal/woosignal.dart';
import 'package:wp_json_api/exceptions/invalid_user_token_exception.dart';
import 'package:wp_json_api/wp_json_api.dart';

import 'package:flutter_app/app/models/class_booking.dart';
import 'package:flutter_app/app/models/user.dart';
import 'package:flutter_app/app/networking/woogym_api_service.dart';
import 'package:flutter_app/bootstrap/app_helper.dart';
import 'package:flutter_app/bootstrap/helpers.dart';
import 'package:flutter_app/bootstrap/wp_json_api_errors.dart';
import 'package:flutter_app/config/storage_keys.dart';

import 'fixtures.dart';
import 'harness.dart';

/// The WooGym plugin's REST API (woogym/v1) and the WP JSON API 5 session.
///
/// WooSignal only shows a member their own orders, so class capacity and the
/// admin participant list come from the store instead.
void main() {
  NyTest.init();

  nySetUpAll(() async {
    await bootTestApp();
  });

  nySetUp(() async {
    AppHelper.instance.appConfig = appConfigFixture();
    resetHttpStub();
    await WPJsonAPI.wpLogout();
    await Auth.logout();
  });

  nyTearDown(() async {
    resetHttpStub();
  });

  nyGroup('wooGymApiBaseUrl', () {
    nyTest(
      'joins the store url and WP JSON path however they were entered',
      () async {
        for (List<String?> input in [
          ["https://gym.com", "wp-json"],
          ["https://gym.com/", "/wp-json"],
          ["https://gym.com//", "/wp-json/"],
          [" https://gym.com ", null],
        ]) {
          expect(
            wooGymApiBaseUrl(input[0], input[1]),
            "https://gym.com/wp-json",
            reason: input.toString(),
          );
        }
        expect(
          wooGymApiBaseUrl("https://gym.com/shop", "api"),
          "https://gym.com/shop/api",
        );
      },
    );
  });

  nyGroup('models', () {
    nyTest('ClassBookings', () async {
      ClassBookings bookings = ClassBookings.fromJson({
        "booked": 3,
        "max_participants": "3",
      });
      expect(bookings.booked, 3);
      expect(bookings.maxParticipants, 3);
      expect(bookings.isFull, isTrue);
      expect(ClassBookings.fromJson({"booked": 1}).isFull, isFalse);
      expect(ClassBookings.fromJson({}).booked, 0);
    });

    nyTest('ClassParticipant', () async {
      ClassParticipant participant = ClassParticipant.fromJson({
        "order_id": 7,
        "first_name": "Leia",
        "last_name": "Organa",
        "email": "leia@example.com",
        "phone": null,
      });
      expect(participant.orderId, 7);
      expect(participant.name, "Leia Organa");
      expect(participant.phone, "");
    });
  });

  nyGroup('isClassBookable', () {
    DateTime day = DateTime.now().add(Duration(days: 7));

    nyTest('asks the store how many places are booked', () async {
      stubHttpJson({"booked": 9, "max_participants": 10});
      expect(
        await isClassBookable(product: gymClassFixture(), day: day),
        isTrue,
      );

      stubHttpJson({"booked": 10, "max_participants": 10});
      expect(
        await isClassBookable(product: gymClassFixture(), day: day),
        isFalse,
      );
    });

    nyTest('does not take the booking when the store cannot say', () async {
      // e.g. the store doesn't have WooGym 1.1.0 yet
      stubHttpJson({"code": "rest_no_route"}, statusCode: 404);
      expect(
        await isClassBookable(product: gymClassFixture(), day: day),
        isFalse,
      );
    });
  });

  nyGroup('WooGymApiService', () {
    nyTest('participants for app admins', () async {
      signInWordPressUser();
      stubHttpJson({
        "participants": [
          {
            "order_id": 1,
            "first_name": "Luke",
            "last_name": "S",
            "email": "l@x.com",
            "phone": "1",
          },
          {
            "order_id": 2,
            "first_name": "Han",
            "last_name": "S",
            "email": "h@x.com",
            "phone": "",
          },
        ],
      });
      List<ClassParticipant>? participants = await WooGymApiService()
          .classParticipants(productId: 101, date: "2026-11-02");
      expect(participants?.map((p) => p.firstName), ["Luke", "Han"]);
    });

    nyTest('members who are not app admins get nothing', () async {
      signInWordPressUser();
      stubHttpJson({"code": "woogym_forbidden"}, statusCode: 403);
      expect(
        await WooGymApiService().classParticipants(
          productId: 101,
          date: "2026-11-02",
        ),
        isNull,
      );
    });

    nyTest('an expired session throws InvalidUserTokenException', () async {
      signInWordPressUser();
      stubHttpJson({"code": "woogym_unauthorized"}, statusCode: 401);
      await expectLater(
        WooGymApiService().isAppAdmin(),
        throwsA(isA<InvalidUserTokenException>()),
      );
    });

    nyTest('admin requests need a login', () async {
      await expectLater(
        WooGymApiService().isAppAdmin(),
        throwsA(isA<InvalidUserTokenException>()),
      );
    });

    nyTest('isAppAdmin', () async {
      signInWordPressUser();
      stubHttpJson({"id": 42, "is_app_admin": true});
      expect(await WooGymApiService().isAppAdmin(), isTrue);
      stubHttpJson({"id": 42, "is_app_admin": false});
      expect(await WooGymApiService().isAppAdmin(), isFalse);
    });
  });

  nyGroup('sessions', () {
    Future<void> signInApp() async {
      await Auth.authenticate(
        data: User.fromUserAuthResponse(userId: "42", token: "abc123"),
      );
      await NyStorage.save(
        StorageKeysConfig.userType,
        'admin',
        inBackpack: true,
      );
    }

    nyTest('a session from wp_json_api 4.x is cleared on start', () async {
      signInWordPressUser(expiresAt: null);
      await signInApp();

      await clearExpiredWpSession();

      expect(await WPJsonAPI.wpUser(), isNull);
      expect(await Auth.isAuthenticated(), isFalse);
      expect(await StorageKeysConfig.userType.read(), isNull);
    });

    nyTest('an expired session is cleared on start', () async {
      signInWordPressUser(
        expiresAt: DateTime.now().millisecondsSinceEpoch ~/ 1000 - 60,
      );
      await signInApp();

      await clearExpiredWpSession();

      expect(await Auth.isAuthenticated(), isFalse);
    });

    nyTest('a valid session is kept', () async {
      signInWordPressUser();
      await signInApp();

      await clearExpiredWpSession();

      expect(await WPJsonAPI.wpUserLoggedIn(), isTrue);
      expect(await Auth.isAuthenticated(), isTrue);
    });

    nyTest('WooSignal gets the token of a logged in member only', () async {
      signInWordPressUser(token: "a" * 64);
      await syncWooSignalCustomer();
      expect(WooSignal.instance.apiProvider.hasWpUserToken, isTrue);

      clearWooSignalCustomer();
      expect(WooSignal.instance.apiProvider.hasWpUserToken, isFalse);

      signInWordPressUser(
        expiresAt: DateTime.now().millisecondsSinceEpoch ~/ 1000 - 60,
      );
      await syncWooSignalCustomer();
      expect(WooSignal.instance.apiProvider.hasWpUserToken, isFalse);
    });
  });
}
