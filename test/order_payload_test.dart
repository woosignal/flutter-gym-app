import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:woosignal/models/payload/order_wc.dart';

import 'package:flutter_app/app/models/cart.dart';
import 'package:flutter_app/app/models/checkout_session.dart';
import 'package:flutter_app/bootstrap/data/order_wc.dart';

import 'fixtures.dart';
import 'harness.dart';

/// `buildOrderWC()` is the payload every completed booking sends to the
/// merchant's WooCommerce store, so it is the single most consequential
/// function in the app. These tests pin the contract field by field.
///
/// The migration changed `payment_method`, `payment_method_title`, `status`,
/// `billing`/`shipping` state + country and added order meta. Those changes are
/// asserted here so a future edit cannot undo them silently.
void main() {
  NyTest.init();

  /// The label suffix `buildOrderWC` appends. Derived the same way the code
  /// does so the assertions hold on any test host.
  final String platformName = Platform.isAndroid ? "Android App" : "iOS App";

  nySetUpAll(() async {
    await bootTestApp();
  });

  nySetUp(() {
    seedAppConfig();
  });

  nyTearDown(() async {
    await resetCheckout();
  });

  /// Put one class in the cart and a complete checkout session behind it.
  Future<void> seedBooking({
    String paymentName = "Stripe",
    String? eventDay = "2026-09-01",
    List<Map<String?, dynamic>> appMetaData = const [
      {"key": "instructor", "value": "Alex"},
      {"key": "class_time", "value": "2026-09-01 07:30"},
      {"key": "gym", "value": "Downtown"},
    ],
    int quantity = 1,
    String subtotal = "12.50",
    int? variationId,
  }) async {
    await Cart.getInstance.clear();
    await Cart.getInstance.addToCart(
      cartLineItem: cartLineItemFixture(
        quantity: quantity,
        subtotal: subtotal,
        variationId: variationId,
        appMetaData: appMetaData,
      ),
    );

    CheckoutSession session = CheckoutSession.getInstance;
    session.clear();
    session.billingDetails = billingDetailsFixture();
    session.paymentType = paymentTypeFixture(name: paymentName);
    session.eventDay = eventDay;
  }

  nyGroup('payment method', () {
    nyTest('Stripe maps to the WooCommerce stripe gateway id', () async {
      await seedBooking(paymentName: "Stripe");

      OrderWC order = await buildOrderWC();

      // `payment_method` has to be a registered gateway id or the merchant
      // cannot refund through it.
      expect(order.paymentMethod, "stripe");
      expect(order.paymentMethodTitle, "Stripe ($platformName)");
    });

    nyTest('CashOnDelivery maps to cod', () async {
      await seedBooking(paymentName: "CashOnDelivery");

      OrderWC order = await buildOrderWC(markPaid: false);

      expect(order.paymentMethod, "cod");
      expect(order.paymentMethodTitle, "Cash on delivery ($platformName)");
    });

    nyTest('PayPal maps to paypal', () async {
      await seedBooking(paymentName: "PayPal");

      OrderWC order = await buildOrderWC();

      expect(order.paymentMethod, "paypal");
      expect(order.paymentMethodTitle, "PayPal ($platformName)");
    });

    nyTest('an unlisted gateway falls back to its lowercased name', () async {
      // The comment in order_wc.dart tells customers to name a custom gateway
      // after its WooCommerce id, which this fallback then passes through.
      await seedBooking(paymentName: "MyCustomGateway");

      OrderWC order = await buildOrderWC();

      expect(order.paymentMethod, "mycustomgateway");
      // No registered label, so the name is used verbatim.
      expect(order.paymentMethodTitle, "MyCustomGateway ($platformName)");
    });

    nyTest('the title always names the platform the order came from', () async {
      await seedBooking();

      OrderWC order = await buildOrderWC();

      expect(order.paymentMethodTitle, startsWith("Stripe ("));
      expect(order.paymentMethodTitle, endsWith("App)"));
    });
  });

  nyGroup('status and set_paid', () {
    nyTest('a paid order is created pending, with set_paid true', () async {
      await seedBooking();

      OrderWC order = await buildOrderWC(markPaid: true);

      // WooCommerce advances a paid `pending` order to processing/completed
      // itself once `set_paid` lands.
      expect(order.status, "pending");
      expect(order.setPaid, isTrue);
    });

    nyTest('an unpaid (cash on delivery) order is created processing',
        () async {
      await seedBooking(paymentName: "CashOnDelivery");

      OrderWC order = await buildOrderWC(markPaid: false);

      // Matching WooCommerce's own COD gateway: stock is reduced and the order
      // is ready to fulfil. `pending` would send no email and be auto-cancelled.
      expect(order.status, "processing");
      expect(order.setPaid, isFalse);
    });

    nyTest('markPaid defaults to true', () async {
      await seedBooking();

      OrderWC order = await buildOrderWC();

      expect(order.setPaid, isTrue);
      expect(order.status, "pending");
    });
  });

  nyGroup('transaction id', () {
    nyTest('is set on the order and kept under our own meta key', () async {
      await seedBooking();

      OrderWC order = await buildOrderWC(transactionId: "pi_3Abc123");

      expect(order.transactionId, "pi_3Abc123");
      // Gateway plugins overwrite `transaction_id` freely, so reconciliation
      // needs a copy that stays put.
      expect(
          order.metaData!
              .firstWhere((m) => m.key == "_woosignal_payment_ref")
              .value,
          "pi_3Abc123");
    });

    nyTest('is omitted when there is none', () async {
      await seedBooking();

      OrderWC order = await buildOrderWC();

      expect(order.transactionId, isNull);
      expect(order.metaData!.where((m) => m.key == "_woosignal_payment_ref"),
          isEmpty);
    });

    nyTest('an empty transaction id is treated as none', () async {
      await seedBooking();

      OrderWC order = await buildOrderWC(transactionId: "");

      expect(order.transactionId, isNull);
      expect(order.metaData!.where((m) => m.key == "_woosignal_payment_ref"),
          isEmpty);
    });
  });

  nyGroup('addresses', () {
    nyTest('billing uses ISO state and country codes', () async {
      await seedBooking();

      OrderWC order = await buildOrderWC();

      expect(order.billing!.firstName, "Jane");
      expect(order.billing!.lastName, "Doe");
      expect(order.billing!.address1, "1 Gym Street");
      expect(order.billing!.city, "Birmingham");
      expect(order.billing!.postcode, "B1 1AA");
      expect(order.billing!.email, "jane@example.com");
      expect(order.billing!.phone, "+1 123 456 7890");
      // "US:AL" is what DefaultShippingState stores; WooCommerce wants "AL".
      expect(order.billing!.state, "AL");
      expect(order.billing!.country, "US");
    });

    nyTest('shipping uses ISO state and country codes', () async {
      await seedBooking();

      OrderWC order = await buildOrderWC();

      expect(order.shipping!.firstName, "Jane");
      expect(order.shipping!.city, "Birmingham");
      expect(order.shipping!.state, "AL");
      expect(order.shipping!.country, "US");
    });

    nyTest('a country with no state sends no state', () async {
      await seedBooking();
      CheckoutSession.getInstance.billingDetails = billingDetailsFixture(
          address: customerAddressFixture(
              countryCode: "SG",
              countryName: "Singapore",
              stateCode: null,
              stateName: null));

      OrderWC order = await buildOrderWC();

      expect(order.billing!.state, isNull);
      expect(order.billing!.country, "SG");
      expect(order.shipping!.state, isNull);
    });

    nyTest('an empty phone number is left off the order', () async {
      await seedBooking();
      CheckoutSession.getInstance.billingDetails = billingDetailsFixture(
          address: customerAddressFixture(phoneNumber: ""));

      OrderWC order = await buildOrderWC();

      expect(order.billing!.phone, isNull);
    });
  });

  nyGroup('order meta', () {
    nyTest('carries the booking date the customer picked', () async {
      await seedBooking(eventDay: "2026-09-14");

      OrderWC order = await buildOrderWC();

      // Everything else about a class can be read back off the product; the
      // date the customer chose cannot, so it has to travel with the order.
      expect(order.metaData!.firstWhere((m) => m.key == "booking_date").value,
          "2026-09-14");
    });

    nyTest('carries the cart items class meta', () async {
      await seedBooking();

      OrderWC order = await buildOrderWC();

      Map<String?, String?> meta = {
        for (var m in order.metaData!) m.key: m.value,
      };

      expect(meta["instructor"], "Alex");
      expect(meta["class_time"], "2026-09-01 07:30");
      expect(meta["gym"], "Downtown");
    });

    nyTest('skips meta entries with no key', () async {
      // A cart written before the migration holds `{<key>: <value>}` entries,
      // so `["key"]` is null. Those degrade to nothing rather than crashing.
      await seedBooking(appMetaData: [
        {"instructor": "Alex"},
        {"key": "", "value": "ignored"},
        {"key": "gym", "value": "Downtown"},
      ]);

      OrderWC order = await buildOrderWC();

      expect(order.metaData!.map((m) => m.key), contains("gym"));
      expect(order.metaData!.map((m) => m.value), isNot(contains("ignored")));
      expect(order.metaData!.where((m) => m.key == ""), isEmpty);
    });

    nyTest('meta_data is left unset when there is nothing to add', () async {
      await seedBooking(eventDay: null, appMetaData: const []);

      OrderWC order = await buildOrderWC();

      expect(order.metaData, isNull);
    });

    nyTest('an empty booking date adds no booking_date entry', () async {
      await seedBooking(eventDay: "");

      OrderWC order = await buildOrderWC();

      expect(order.metaData!.where((m) => m.key == "booking_date"), isEmpty);
    });
  });

  nyGroup('line items', () {
    nyTest('mirror the cart, with the subtotal multiplied by quantity',
        () async {
      await seedBooking(quantity: 3, subtotal: "12.50");

      OrderWC order = await buildOrderWC();

      expect(order.lineItems, hasLength(1));
      LineItems line = order.lineItems!.first;
      expect(line.name, "Morning HIIT");
      expect(line.productId, 101);
      expect(line.quantity, 3);
      expect(line.subtotal, "37.5");
      // A simple product carries no variation id.
      expect(line.variationId, isNull);
    });

    nyTest('a variation keeps its variation id', () async {
      await seedBooking(variationId: 55);

      OrderWC order = await buildOrderWC();

      expect(order.lineItems!.first.variationId, 55);
    });

    nyTest('a zero variation id is treated as no variation', () async {
      await seedBooking(variationId: 0);

      OrderWC order = await buildOrderWC();

      expect(order.lineItems!.first.variationId, isNull);
    });

    nyTest('an empty cart produces an empty line item list', () async {
      await seedBooking();
      await Cart.getInstance.clear();

      OrderWC order = await buildOrderWC();

      expect(order.lineItems, isEmpty);
    });

    nyTest('every cart line becomes a line item', () async {
      await seedBooking();
      await Cart.getInstance.addToCart(
          cartLineItem: cartLineItemFixture(
              name: "Evening Yoga", productId: 202, subtotal: "9.00"));

      OrderWC order = await buildOrderWC();

      expect(order.lineItems, hasLength(2));
      expect(order.lineItems!.map((l) => l.productId), containsAll([101, 202]));
    });
  });

  nyGroup('customer and currency', () {
    nyTest('currency comes from the app config, uppercased', () async {
      seedAppConfig(app: appConfigFixture(currencyCode: "gbp"));
      await seedBooking();

      OrderWC order = await buildOrderWC();

      expect(order.currency, "GBP");
    });

    nyTest('no signed-in WP user means no customer id', () async {
      // WPJsonAPI.wpUser() reads the (mocked, empty) secure storage, so this is
      // the guest path.
      await seedBooking();

      OrderWC order = await buildOrderWC();

      expect(order.customerId, isNull);
    });
  });

  nyGroup('shipping, fees, coupons and notes', () {
    nyTest('a shipping selection becomes a shipping line', () async {
      await seedBooking();
      CheckoutSession.getInstance.shippingType = flatRateFixture(cost: "5.00");

      OrderWC order = await buildOrderWC();

      expect(order.shippingLines, hasLength(1));
      expect(order.shippingLines!.first.methodId, "flat_rate");
      expect(order.shippingLines!.first.methodTitle, "Flat rate");
      expect(order.shippingLines!.first.total, "5.00");
    });

    nyTest('an order with no shipping type still builds', () async {
      // Regression test. A gym class is not shipped: nothing in WooGym ever
      // assigns a shipping type and checkout_details_page.dart clears it. Until
      // this was fixed, `buildOrderWC` threw a null check error here for every
      // store that had not ticked "disable shipping" on WooSignal, so no
      // booking could ever be completed.
      await seedBooking();
      expect(CheckoutSession.getInstance.shippingType, isNull);

      OrderWC order = await buildOrderWC();

      expect(order.shippingLines, isEmpty);
      expect(order.lineItems, hasLength(1));
    });

    nyTest('shipping lines stay empty when the store disables shipping',
        () async {
      seedAppConfig(app: appConfigFixture(disableShipping: 1));
      await seedBooking();
      CheckoutSession.getInstance.shippingType = flatRateFixture(cost: "5.00");

      OrderWC order = await buildOrderWC();

      expect(order.shippingLines, isEmpty);
    });

    nyTest('a tax rate becomes a taxable fee line', () async {
      await seedBooking(subtotal: "100.00");

      OrderWC order = await buildOrderWC(taxRate: taxRateFixture(rate: "20"));

      expect(order.feeLines, hasLength(1));
      expect(order.feeLines!.first.name, "VAT");
      expect(order.feeLines!.first.total, "20.00");
      expect(order.feeLines!.first.taxStatus, "taxable");
      expect(order.feeLines!.first.taxClass, "");
    });

    nyTest('no tax rate means no fee lines', () async {
      await seedBooking();

      OrderWC order = await buildOrderWC();

      expect(order.feeLines, isNull);
    });

    nyTest('a coupon becomes a coupon line', () async {
      await seedBooking();
      CheckoutSession.getInstance.coupon = couponFixture(code: "SAVE10");

      OrderWC order = await buildOrderWC();

      expect(order.couponLines, hasLength(1));
      expect(order.couponLines!.first.code, "SAVE10");
    });

    nyTest('a customer note is passed through, an empty one is not', () async {
      await seedBooking();
      CheckoutSession.getInstance.customerNote = "Please call on arrival";

      OrderWC withNote = await buildOrderWC();
      expect(withNote.customerNote, "Please call on arrival");

      CheckoutSession.getInstance.customerNote = "";
      OrderWC withoutNote = await buildOrderWC();
      expect(withoutNote.customerNote, isNull);
    });
  });

  nyGroup('the payload as WooCommerce receives it', () {
    nyTest('serialises to the expected json', () async {
      await seedBooking(paymentName: "Stripe", eventDay: "2026-09-01");

      OrderWC order = await buildOrderWC(transactionId: "pi_3Abc123");
      Map<String, dynamic> json = order.toJson();

      expect(json['payment_method'], "stripe");
      expect(json['payment_method_title'], "Stripe ($platformName)");
      expect(json['set_paid'], isTrue);
      expect(json['status'], "pending");
      expect(json['currency'], "USD");
      expect(json['transaction_id'], "pi_3Abc123");
      expect(json['billing']['state'], "AL");
      expect(json['billing']['country'], "US");
      expect(json['shipping']['country'], "US");
      expect(json['line_items'], hasLength(1));
      expect(
          (json['meta_data'] as List)
              .map((m) => m['key'])
              .toList(),
          containsAll([
            "_woosignal_payment_ref",
            "booking_date",
            "instructor",
            "class_time",
            "gym",
          ]));
      // Not a guest checkout field - omitted rather than sent as null.
      expect(json.containsKey('customer_id'), isFalse);
    });
  });
}
