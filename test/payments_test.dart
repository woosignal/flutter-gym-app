import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:woosignal/woosignal.dart';

import 'package:flutter_app/app/models/payment_type.dart';
import 'package:flutter_app/bootstrap/helpers.dart';
import 'package:flutter_app/bootstrap/paypal/paypal_service.dart';
import 'package:flutter_app/config/payment_gateways.dart';
import 'package:flutter_app/bootstrap/env.g.dart';

import 'fixtures.dart';
import 'harness.dart';

/// The gateways a customer can pay with, and the PayPal service.
///
/// The app asks WooSignal to create and execute PayPal payments (WooSignal
/// holds the store's PayPal secret). Nothing here leaves the process:
/// WooSignal's replies are stubbed on the SDK's Dio client.
void main() {
  NyTest.init();

  nySetUpAll(() async {
    await bootTestApp();
  });

  nySetUp(() {
    seedAppConfig();
  });

  /// A PayPal service whose requests to WooSignal are answered by
  /// [responder] instead of going out.
  PaypalServices paypalWith(
      Future<ResponseBody> Function(RequestOptions options) responder) {
    Dio dio = WooSignal.instance.apiProvider.dio;
    HttpClientAdapter original = dio.httpClientAdapter;
    dio.httpClientAdapter = _StubAdapter(responder);
    addTearDown(() => dio.httpClientAdapter = original);
    return PaypalServices();
  }

  /// A JSON body, as WooSignal would send it.
  ResponseBody jsonBody(Object data, {int statusCode = 200}) =>
      ResponseBody.fromString(jsonEncode(data), statusCode,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType]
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

  nyGroup('creating a PayPal payment', () {
    nyTest('asks WooSignal, never PayPal, with no PayPal credentials',
        () async {
      late RequestOptions sent;
      Map result = await paypalWith((RequestOptions options) async {
        sent = options;
        return jsonBody({
          'status': "200",
          'result': {
            'payment_id': "PAYID-TEST",
            'approval_url': "https://paypal.test/approve",
            'return_url': "https://api.woosignal.com/v3/paypal/return",
            'cancel_url': "https://api.woosignal.com/v3/paypal/cancel",
          }
        });
      }).createPaypalPayment([
        {
          'amount': {'total': "25.00", 'currency': "GBP"}
        }
      ], note: "Thanks");

      expect(result['error'], isFalse);
      expect(result['paymentId'], "PAYID-TEST");
      expect(result['approvalUrl'], "https://paypal.test/approve");
      expect(result['returnUrl'], "https://api.woosignal.com/v3/paypal/return");
      expect(result['cancelUrl'], "https://api.woosignal.com/v3/paypal/cancel");

      expect(sent.uri.host, "api.woosignal.com");
      expect(sent.uri.path, "/v3/paypal/payment");
      expect(sent.headers['Authorization'], "Bearer test-app-key");
      expect(jsonDecode((sent.data as Map)['data'] as String), {
        'transactions': [
          {
            'amount': {'total': "25.00", 'currency': "GBP"}
          }
        ],
        'note_to_payer': "Thanks",
      });
    });

    nyTest('reports a refusal from WooSignal without leaking it', () async {
      Map result = await paypalWith((_) async => jsonBody({
            'status': "paypal_disabled",
            'message': "PayPal is not enabled for this store"
          }, statusCode: 403))
          .createPaypalPayment([
        {'amount': {}}
      ]);

      expect(result['error'], isTrue);
      expect(result['message'], "Payment Failed.");
      expect(result['status'], "paypal_disabled");
    });

    nyTest('reports a payment WooSignal created without an approval link',
        () async {
      Map result = await paypalWith(
              (_) async => jsonBody({'status': "200", 'result': {}}))
          .createPaypalPayment([
        {'amount': {}}
      ]);

      expect(result['error'], isTrue);
    });

    nyTest('an unreachable WooSignal is an error, not a crash', () async {
      Map result = await paypalWith((_) async => throw StateError("offline"))
          .createPaypalPayment([
        {'amount': {}}
      ]);

      expect(result['error'], isTrue);
      expect(result['message'], "Payment Failed.");
    });
  });

  nyGroup('capturing a PayPal payment', () {
    nyTest('hands back the executed payment and its sale id', () async {
      late RequestOptions sent;
      Map result = await paypalWith((RequestOptions options) async {
        sent = options;
        return jsonBody({
          'status': "200",
          'result': {
            'sale_id': "5TY12345AB678901C",
            'payment': {'id': "PAYID-TEST", 'state': "approved"}
          }
        });
      }).executePayment("PAYID-TEST", "PAYER1");

      expect(result['error'], isFalse);
      expect(result['message'], "Success");
      expect(result['data']['state'], "approved");
      expect(result['saleId'], "5TY12345AB678901C");

      expect(sent.uri.path, "/v3/paypal/payment/PAYID-TEST/execute");
      expect(jsonDecode((sent.data as Map)['data'] as String),
          {'payer_id': "PAYER1"});
    });

    nyTest('reports a refused capture', () async {
      Map result = await paypalWith((_) async => jsonBody({
            'status': "paypal_error",
            'message': "Payer has not approved payment"
          }, statusCode: 502))
          .executePayment("PAYID-TEST", "PAYER1");

      expect(result['error'], isTrue);
      expect(result['message'], "Payment Failed.");
      expect(result['data'], isNull);
    });

    nyTest('never puts a raw exception in the message the customer reads',
        () async {
      Map result = await paypalWith((_) async => throw StateError("boom"))
          .executePayment("PAYID-TEST", "PAYER1");

      expect(result['error'], isTrue);
      expect(result['message'], isA<String>());
      expect(result['message'], "Payment Failed.");
      expect(result['message'], isNot(contains("Exception")));
    });
  });

  nyGroup('the PayPal credentials', () {
    nyTest('are not in the app at all', () async {
      // Anything in .env is compiled into the app. The PayPal secret lives on
      // WooSignal, which makes the PayPal calls.
      expect(Env.containsKey('PAYPAL_SECRET_KEY'), isFalse);
      expect(Env.containsKey('PAYPAL_CLIENT_ID'), isFalse);
      expect(Env.containsKey('PAYPAL_LIVE_MODE'), isFalse);
    });
  });
}

/// A Dio adapter that answers from a callback instead of the network.
class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.responder);

  final Future<ResponseBody> Function(RequestOptions options) responder;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(RequestOptions options,
          Stream<Uint8List>? requestStream, Future<void>? cancelFuture) =>
      responder(options);
}
