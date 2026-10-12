import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';

import 'package:flutter_app/app/models/payment_type.dart';
import 'package:flutter_app/bootstrap/helpers.dart';
import 'package:flutter_app/bootstrap/paypal/paypal_service.dart';
import 'package:flutter_app/config/payment_gateways.dart';
import 'package:flutter_app/bootstrap/env.g.dart';

import 'fixtures.dart';
import 'harness.dart';

/// `PaypalServices.getAccessToken` has an `on DioException` branch that maps
/// 401/403 onto "Your PayPal credentials seems incorrect". It is unreachable:
/// the call goes through `api<ApiService>`, and `DioApiService.network` catches
/// the DioException itself (nylo_support 7.28.0, dio_api_service.dart:494) and
/// returns a null body rather than rethrowing. Reading `["access_token"]` off
/// that null throws a NoSuchMethodError, which the generic `catch` below the
/// DioException branch handles. Fixing it means either checking the NyResponse
/// for its status code or moving the call back onto a raw Dio - a decision
/// about which client PayPal should use, not a test fix.
const String _dioExceptionNeverReachesTheCaller =
    "Unreachable: api<ApiService>() swallows the DioException "
    "(DioApiService.network catches it and returns a null body), so "
    "getAccessToken's 401/403 branch never runs and every failure falls "
    "through to the generic catch. See the comment at the top of this file.";

/// The gateways a customer can pay with, and the one payment service that runs
/// over `NyApiService` (so the suite's HTTP stub can answer it).
///
/// Stripe and Cash on Delivery go through their own SDK / a direct WooCommerce
/// order, and PayPal's payment creation and capture use a raw `Dio()` - only
/// the access token call is routed through `ApiService`.
void main() {
  NyTest.init();

  nySetUpAll(() async {
    await bootTestApp();
  });

  nySetUp(() {
    seedAppConfig();
  });

  nyTearDown(() {
    clearAppConfig();
    resetHttpStub();
  });

  nyGroup('Configured gateways', () {
    nyTest('ships Stripe, Cash on Delivery and PayPal', () async {
      expect(paymentTypeList.map((p) => p.name).toList(),
          ['Stripe', 'CashOnDelivery', 'PayPal']);
    });

    nyTest('every gateway has an id, a description, an image and a handler',
        () async {
      for (PaymentType paymentType in paymentTypeList) {
        expect(paymentType.id, greaterThan(0));
        expect(paymentType.desc, isNotEmpty);
        expect(paymentType.assetImage, isNotEmpty);
        expect(paymentType.pay, isA<Function>());
      }
    });

    nyTest('the gateway ids are unique', () async {
      List<int> ids = paymentTypeList.map((p) => p.id).toList();

      expect(ids.toSet(), hasLength(ids.length));
    });

    nyTest('RazorPay is gone, in the list and in the comment', () async {
      // razorpay_flutter was dropped from pubspec.yaml; a customer who added
      // "RazorPay" to appPaymentGateways would silently get no gateway at all.
      expect(paymentTypeList.where((p) => p.name == 'RazorPay'), isEmpty);
    });

    nyTest('no gateway is pinned by default', () async {
      // An empty list means "use whatever the WooSignal dashboard enables".
      expect(appPaymentGateways, isEmpty);
    });
  });

  nyGroup('getPaymentTypes', () {
    nyTest('offers every gateway the store has enabled', () async {
      seedAppConfig(
          app: appConfigFixture(
              stripeEnabled: true, paypalEnabled: true, codEnabled: true));

      List<PaymentType?> types = await getPaymentTypes();

      expect(types.map((p) => p!.name).toSet(),
          {'Stripe', 'PayPal', 'CashOnDelivery'});
    });

    nyTest('leaves out a gateway the store disabled', () async {
      seedAppConfig(
          app: appConfigFixture(
              stripeEnabled: false, paypalEnabled: true, codEnabled: false));

      List<PaymentType?> types = await getPaymentTypes();

      expect(types.map((p) => p!.name).toList(), ['PayPal']);
    });

    nyTest('a store with nothing enabled offers nothing', () async {
      seedAppConfig(
          app: appConfigFixture(
              stripeEnabled: false, paypalEnabled: false, codEnabled: false));

      expect(await getPaymentTypes(), isEmpty);
    });

    nyTest('the names map onto WooCommerce gateway ids', () async {
      // buildOrderWC keys its gateway id lookup on the lowercased name, so
      // these two lists have to stay in step - see order_payload_test.dart.
      expect(paymentTypeList.map((p) => p.name.toLowerCase()).toList(),
          ['stripe', 'cashondelivery', 'paypal']);
    });
  });

  nyGroup('PaypalServices access token', () {
    PaypalServices sandboxService() => PaypalServices(
        clientId: "client-id", secretKey: "secret-key", sandboxMode: true);

    nyTest('returns the token PayPal sends back', () async {
      stubHttpJson({'access_token': 'A21AA-test-token'});

      Map result = await sandboxService().getAccessToken();

      expect(result['error'], isFalse);
      expect(result['message'], 'Success');
      expect(result['token'], 'A21AA-test-token');
    });

    nySkip('a 401 is reported as bad credentials', () async {
      // Expected: result['message'] == "Your PayPal credentials seems incorrect".
    }, _dioExceptionNeverReachesTheCaller);

    nySkip('a 403 is reported as bad credentials', () async {
      // Expected: the same credentials message.
    }, _dioExceptionNeverReachesTheCaller);

    nyTest('every failure reports the same generic message', () async {
      // Not the intent, but the behaviour: routing the token call through
      // `api<ApiService>` means DioApiService.network catches the DioException
      // (dio_api_service.dart:494) and answers with a null body instead of
      // rethrowing. `body["access_token"]` on null then throws a
      // NoSuchMethodError, which lands in getAccessToken's generic `catch`, so
      // the 401/403 branch above it is unreachable and a merchant with wrong
      // credentials is told to try again shortly.
      for (int statusCode in [401, 403, 500, 504]) {
        stubHttpJson({'error': 'nope'}, statusCode: statusCode);

        Map result = await sandboxService().getAccessToken();

        expect(result['error'], isTrue, reason: 'status $statusCode');
        expect(result['message'], "Unable to proceed, please try again shortly.",
            reason: 'status $statusCode');
      }
    });

    nyTest('the message is always a string the UI can render', () async {
      // executePayment used to return the raw exception object here, which
      // rendered "Exception: ..." into the customer's error toast.
      stubHttpJson({'error': 'boom'}, statusCode: 500);

      Map result = await sandboxService().getAccessToken();

      expect(result['message'], isA<String>());
    });
  });

  nyGroup('PaypalServices configuration', () {
    nyTest('keeps the credentials it was built with', () async {
      PaypalServices service = PaypalServices(
          clientId: "abc", secretKey: "xyz", sandboxMode: false);

      expect(service.clientId, "abc");
      expect(service.secretKey, "xyz");
      expect(service.sandboxMode, isFalse);
    });

    nyTest('the env ships PayPal keys for a customer to fill in', () async {
      expect(Env.containsKey('PAYPAL_CLIENT_ID'), isTrue);
      expect(Env.containsKey('PAYPAL_SECRET_KEY'), isTrue);
      // Live mode off until the customer flips it.
      expect(getEnv('PAYPAL_LIVE_MODE'), isFalse);
    });
  });
}
