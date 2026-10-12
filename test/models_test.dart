import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:woosignal/models/response/product.dart' as ws_product;
import 'package:woosignal/models/response/shipping_method.dart';
import 'package:wp_json_api/models/wp_meta_meta.dart';

import 'package:flutter_app/app/models/billing_details.dart';
import 'package:flutter_app/app/models/cart_line_item.dart';
import 'package:flutter_app/app/models/customer_address.dart';
import 'package:flutter_app/app/models/customer_country.dart';
import 'package:flutter_app/app/models/default_shipping.dart';
import 'package:flutter_app/app/models/payment_type.dart';
import 'package:flutter_app/app/models/shipping_type.dart';
import 'package:flutter_app/app/models/user.dart';
import 'package:flutter_app/config/storage_keys.dart';

import 'fixtures.dart';
import 'harness.dart';

/// Every model in lib/app/models/ - round trips, defaults and null handling.
///
/// These types are what the app persists to `NyStorage`, so an installed app
/// reads back exactly what a previous version wrote. A change in any of these
/// shapes is a data migration, not a refactor.
void main() {
  NyTest.init();

  nySetUpAll(() async {
    await bootTestApp();
    seedAppConfig();
  });

  nyGroup('CartLineItem', () {
    nyTest('defaults to a quantity of one', () async {
      CartLineItem item = CartLineItem(name: "Yoga", productId: 7);

      expect(item.quantity, 1);
      expect(item.metaData, isEmpty);
      expect(item.appMetaData, isEmpty);
      expect(item.variationId, isNull);
    });

    nyTest('round trips through json', () async {
      CartLineItem item = cartLineItemFixture(
        quantity: 3,
        subtotal: "12.50",
        total: "12.50",
        variationId: 55,
        categories: [categoryFixture(4, "Classes")],
        appMetaData: [
          {"key": "instructor", "value": "Alex"},
          {"key": "class_time", "value": "2026-09-01 07:30"},
        ],
      );
      item.imageSrc = "https://example.com/a.png";
      item.variationOptions = "Size: L";
      item.stockStatus = "instock";
      item.isManagedStock = true;
      item.stockQuantity = 9;
      item.shippingClassId = "0";
      item.taxClass = "";
      item.shippingIsTaxable = false;
      item.salePrice = "";
      item.regularPrice = "12.50";

      CartLineItem restored =
          CartLineItem.fromJson(jsonDecode(jsonEncode(item.toJson())));

      expect(restored.name, item.name);
      expect(restored.productId, item.productId);
      expect(restored.variationId, 55);
      expect(restored.quantity, 3);
      expect(restored.subtotal, "12.50");
      expect(restored.total, "12.50");
      expect(restored.taxStatus, "taxable");
      expect(restored.onSale, false);
      expect(restored.imageSrc, "https://example.com/a.png");
      expect(restored.variationOptions, "Size: L");
      expect(restored.stockStatus, "instock");
      expect(restored.isManagedStock, isTrue);
      expect(restored.stockQuantity, 9);
      expect(restored.categories!.first.id, 4);
      expect(restored.appMetaData, hasLength(2));
      expect(restored.appMetaData.first["key"], "instructor");
      expect(restored.appMetaData.first["value"], "Alex");
    });

    nyTest('survives a cart with no categories and no meta', () async {
      CartLineItem item = CartLineItem(name: "Yoga", productId: 7);

      CartLineItem restored =
          CartLineItem.fromJson(jsonDecode(jsonEncode(item.toJson())));

      // toJson writes [] for a null categories list, so it comes back empty
      // rather than null.
      expect(restored.categories, isEmpty);
      expect(restored.metaData, isEmpty);
      expect(restored.appMetaData, isEmpty);
      expect(restored.isManagedStock, isFalse);
    });

    nyTest('is_managed_stock falls back to false when it is not a bool',
        () async {
      CartLineItem restored = CartLineItem.fromJson({
        "name": "Yoga",
        "product_id": 7,
        "quantity": 1,
        "shipping_class_id": "0",
        "is_managed_stock": 1,
      });

      expect(restored.isManagedStock, isFalse);
    });

    nyTest('tolerates the legacy app_meta_data shape', () async {
      // An app installed before the migration holds `{<key>: <value>}` entries
      // in its CART_SESSION. order_wc.dart reads `["key"]` and skips empties,
      // so an old cart degrades to no order meta rather than crashing.
      CartLineItem restored = CartLineItem.fromJson({
        "name": "Yoga",
        "product_id": 7,
        "quantity": 1,
        "shipping_class_id": "0",
        "app_meta_data": [
          {"instructor": "Alex"}
        ],
      });

      expect(restored.appMetaData, hasLength(1));
      expect(restored.appMetaData.first["key"], isNull);
      expect(restored.appMetaData.first["instructor"], "Alex");
    });

    nyTest('builds the two meta shapes from a product', () async {
      ws_product.Product product = gymClassFixture(instructor: "Alex");

      CartLineItem item =
          CartLineItem.fromProduct(quantityAmount: 2, product: product);

      expect(item.name, "Morning HIIT");
      expect(item.productId, 101);
      expect(item.quantity, 2);
      expect(item.subtotal, "12.50");
      expect(item.total, "12.50");
      expect(item.taxStatus, "taxable");
      // appMetaData is the shape order_wc.dart reads: explicit key/value pairs.
      expect(item.appMetaData.first.keys.toSet(), {"key", "value"});
      expect(
          item.appMetaData
              .firstWhere((m) => m["key"] == "instructor")["value"],
          "Alex");
      // metaData keeps the legacy single-entry shape.
      expect(item.metaData.first.keys.first, "instructor");
      // No product image, so the env placeholder is used.
      expect(item.imageSrc, getEnv("PRODUCT_PLACEHOLDER_IMAGE"));
    });

    nyTest('uses the products first image when it has one', () async {
      ws_product.Product product =
          gymClassFixture(imageUrls: ["https://example.com/class.png"]);

      CartLineItem item = CartLineItem.fromProduct(product: product);

      expect(item.imageSrc, "https://example.com/class.png");
      expect(item.quantity, 1);
    });

    nyTest('totals and prices are quantity aware', () async {
      CartLineItem item = cartLineItemFixture(quantity: 3, subtotal: "12.50");

      expect(item.getCartTotal(), "37.50");
      // getPrice is the unit price, not the line total.
      expect(item.getPrice(), "12.50");
      expect(item.getPrice(formatToCurrency: true), "\$12.50");
    });
  });

  nyGroup('CustomerAddress', () {
    nyTest('round trips through json, keeping the country and state', () async {
      CustomerAddress address = customerAddressFixture();

      CustomerAddress restored =
          CustomerAddress.fromJson(jsonDecode(jsonEncode(address.toJson())));

      expect(restored.firstName, "Jane");
      expect(restored.lastName, "Doe");
      expect(restored.addressLine, "1 Gym Street");
      expect(restored.city, "Birmingham");
      expect(restored.postalCode, "B1 1AA");
      expect(restored.emailAddress, "jane@example.com");
      expect(restored.phoneNumber, "+1 123 456 7890");
      expect(restored.customerCountry!.countryCode, "US");
      expect(restored.customerCountry!.name, "United States");
      expect(restored.customerCountry!.state!.code, "US:AL");
      expect(restored.customerCountry!.state!.name, "Alabama");
    });

    nyTest('omits an empty phone number from json', () async {
      CustomerAddress address = customerAddressFixture(phoneNumber: "");

      expect(address.toJson().containsKey('phone_number'), isFalse);
    });

    nyTest('initAddress produces an empty, incomplete address', () async {
      CustomerAddress address = CustomerAddress();
      address.initAddress();

      expect(address.firstName, "");
      expect(address.customerCountry, isNotNull);
      expect(address.customerCountry!.hasState(), isFalse);
      expect(address.hasMissingFields(), isTrue);
    });

    nyTest('hasMissingFields checks every required field', () async {
      expect(customerAddressFixture().hasMissingFields(), isFalse);

      expect(customerAddressFixture(firstName: "").hasMissingFields(), isTrue);
      expect(customerAddressFixture(lastName: "").hasMissingFields(), isTrue);
      expect(customerAddressFixture(addressLine: "").hasMissingFields(), isTrue);
      expect(customerAddressFixture(city: "").hasMissingFields(), isTrue);
      expect(customerAddressFixture(postalCode: "").hasMissingFields(), isTrue);
    });

    nyTest('a country with no state does not need one', () async {
      CustomerAddress address =
          customerAddressFixture(stateCode: null, stateName: null);

      expect(address.customerCountry!.hasState(), isFalse);
      expect(address.hasMissingFields(), isFalse);
    });

    nyTest('addressFull and nameFull join what is set', () async {
      CustomerAddress address = customerAddressFixture();

      expect(address.addressFull(),
          "1 Gym Street, Birmingham, B1 1AA, Alabama, United States");
      expect(address.nameFull(), "Jane, Doe");
    });

    nyTest('addressFull skips empty parts', () async {
      CustomerAddress address = customerAddressFixture(
          addressLine: "", city: "", stateCode: null, stateName: null);

      expect(address.addressFull(), "B1 1AA, United States");
    });

    nyTest('toUserMetaDataItem strips the country prefix off the state',
        () async {
      List<WpMetaData> meta =
          customerAddressFixture().toUserMetaDataItem("billing");

      Map<String?, String?> byKey = {
        for (var m in meta) m.key: m.value,
      };

      expect(byKey["billing_first_name"], "Jane");
      expect(byKey["billing_address_1"], "1 Gym Street");
      expect(byKey["billing_postcode"], "B1 1AA");
      expect(byKey["billing_country"], "US");
      // "US:AL" is stored, "AL" is what WooCommerce wants.
      expect(byKey["billing_state"], "AL");
      expect(byKey["billing_email"], "jane@example.com");
    });

    nyTest('shipping meta carries no email address', () async {
      List<WpMetaData> meta =
          customerAddressFixture().toUserMetaDataItem("shipping");

      expect(meta.where((m) => m.key == "shipping_email"), isEmpty);
      expect(meta.where((m) => m.key == "shipping_state").first.value, "AL");
    });
  });

  nyGroup('CustomerCountry', () {
    nyTest('round trips through json', () async {
      CustomerCountry country = CustomerCountry(
          countryCode: "GB",
          name: "United Kingdom",
          state: DefaultShippingState(code: "GB:ENG", name: "England"));

      CustomerCountry restored =
          CustomerCountry.fromJson(jsonDecode(jsonEncode(country.toJson())));

      expect(restored.countryCode, "GB");
      expect(restored.name, "United Kingdom");
      expect(restored.state!.code, "GB:ENG");
      expect(restored.state!.name, "England");
      expect(restored.hasState(), isTrue);
    });

    nyTest('fromJson survives a null map', () async {
      CustomerCountry country = CustomerCountry.fromJson(null);

      expect(country.countryCode, isNull);
      expect(country.name, isNull);
      expect(country.state, isNull);
      expect(country.hasState(), isFalse);
    });

    nyTest('hasState is false when the state has no name', () async {
      CustomerCountry country = CustomerCountry(
          countryCode: "US",
          name: "United States",
          state: DefaultShippingState(code: "US:AL", name: null));

      expect(country.hasState(), isFalse);
    });

    nyTest('fromDefaultShipping picks a lone state automatically', () async {
      DefaultShipping oneState = DefaultShipping(code: "SG", country: "Singapore", states: [
        DefaultShippingState(code: "SG:01", name: "Singapore")
      ]);

      CustomerCountry country =
          CustomerCountry.fromDefaultShipping(defaultShipping: oneState);

      expect(country.countryCode, "SG");
      expect(country.name, "Singapore");
      expect(country.state!.name, "Singapore");
    });

    nyTest('fromDefaultShipping leaves the state unset when there are many',
        () async {
      DefaultShipping manyStates =
          DefaultShipping(code: "US", country: "United States", states: [
        DefaultShippingState(code: "US:AL", name: "Alabama"),
        DefaultShippingState(code: "US:AK", name: "Alaska"),
      ]);

      CustomerCountry country =
          CustomerCountry.fromDefaultShipping(defaultShipping: manyStates);

      expect(country.state, isNull);
      expect(country.hasState(), isFalse);
    });

    nyTest('fromWpMeta joins the country and state codes', () async {
      DefaultShipping shipping =
          DefaultShipping(code: "US", country: "United States", states: [
        DefaultShippingState(code: "US:AL", name: "Alabama"),
      ]);

      CustomerCountry country = CustomerCountry.fromWpMeta(
          {"country": "US", "state": "AL"}, shipping);

      expect(country.countryCode, "US");
      expect(country.name, "United States");
      expect(country.state!.name, "Alabama");
    });

    nyTest('fromWpMeta leaves the state null when it is not in the list',
        () async {
      DefaultShipping shipping =
          DefaultShipping(code: "US", country: "United States", states: []);

      CustomerCountry country = CustomerCountry.fromWpMeta(
          {"country": "US", "state": "ZZ"}, shipping);

      expect(country.state, isNull);
    });
  });

  nyGroup('DefaultShippingState', () {
    nyTest('round trips through json', () async {
      DefaultShippingState state =
          DefaultShippingState(code: "US:AL", name: "Alabama");

      DefaultShippingState restored =
          DefaultShippingState.fromJson(jsonDecode(jsonEncode(state.toJson())));

      expect(restored.code, "US:AL");
      expect(restored.name, "Alabama");
    });
  });

  nyGroup('ShippingType', () {
    nyTest('flat rate reports its own cost and title', () async {
      ShippingType shipping = flatRateFixture(cost: "5.00");

      expect(shipping.getTotal(), "5.00");
      expect(shipping.getTotal(withFormatting: true), "\$5.00");
      expect(shipping.getTitle(), "Flat rate");
      expect(shipping.toShippingLineFee(), {
        "method_title": "Flat rate",
        "method_id": "flat_rate",
        "total": "5.00",
      });
    });

    nyTest('free shipping reports its own cost and title', () async {
      ShippingType shipping = ShippingType(
          methodId: "free_shipping",
          cost: "0",
          minimumValue: "0",
          object: FreeShipping(
              id: 2, title: "Free shipping", methodId: "free_shipping", cost: "0"));

      expect(shipping.getTitle(), "Free shipping");
      expect(shipping.toShippingLineFee()!["method_id"], "free_shipping");
    });

    nyTest('local pickup reports its own cost and title', () async {
      ShippingType shipping = ShippingType(
          methodId: "local_pickup",
          cost: "2.00",
          minimumValue: "0",
          object: LocalPickup(
              id: 3, title: "Local pickup", methodId: "local_pickup", cost: "2.00"));

      expect(shipping.getTitle(), "Local pickup");
      expect(shipping.toShippingLineFee()!["total"], "2.00");
    });

    nyTest('an unknown method id yields no shipping line', () async {
      ShippingType shipping = ShippingType(
          methodId: "something_else",
          cost: "1.00",
          minimumValue: "0",
          object: FlatRate(id: 1, title: "x", methodId: "x", cost: "1.00"));

      expect(shipping.getTotal(), "0");
      expect(shipping.getTitle(), "");
      expect(shipping.toShippingLineFee(), isNull);
    });

    nyTest('a shipping type with no object is inert', () async {
      ShippingType shipping =
          ShippingType(methodId: "flat_rate", cost: "5.00", minimumValue: "0");

      expect(shipping.getTotal(), "0");
      expect(shipping.getTitle(), "");
      expect(shipping.toShippingLineFee(), isNull);
    });

    nyTest('toJson keeps the selection', () async {
      Map<String, dynamic> json = flatRateFixture(cost: "5.00").toJson();

      expect(json['methodId'], "flat_rate");
      expect(json['cost'], "5.00");
      expect(json['minimumValue'], "0");
      expect(json['object'], isA<FlatRate>());
    });
  });

  nyGroup('BillingDetails', () {
    nyTest('initSession gives it two empty addresses', () async {
      BillingDetails details = BillingDetails();
      details.initSession();

      expect(details.billingAddress, isNotNull);
      expect(details.shippingAddress, isNotNull);
      expect(details.rememberDetails, isNull);
    });

    nyTest('createStripeDetails uses the state name, not its code', () async {
      Map<String, dynamic> stripe =
          billingDetailsFixture().createStripeDetails();

      expect(stripe['address']['line1'], "1 Gym Street");
      expect(stripe['address']['city'], "Birmingham");
      expect(stripe['address']['postal_code'], "B1 1AA");
      // Stripe wants the human readable state here; the WooCommerce order gets
      // the ISO code instead (see order_payload_test.dart).
      expect(stripe['address']['state'], "Alabama");
      expect(stripe['address']['country'], "US");
      expect(stripe['email'], "jane@example.com");
      expect(stripe['name'], "Jane, Doe");
      expect(stripe['phone'], "+1 123 456 7890");
      expect(stripe['shipping']['name'], "Jane, Doe");
    });

    nyTest('createStripeDetails drops fields that are not set', () async {
      BillingDetails details = BillingDetails();
      details.billingAddress = CustomerAddress(
          firstName: "Jane", lastName: "Doe", customerCountry: CustomerCountry());
      details.shippingAddress = details.billingAddress;

      Map<String, dynamic> stripe = details.createStripeDetails();

      expect(stripe['address'].containsKey('line1'), isFalse);
      expect(stripe['address'].containsKey('country'), isFalse);
      expect(stripe.containsKey('email'), isFalse);
      expect(stripe.containsKey('phone'), isFalse);
    });

    nyTest('getShippingAddressStripe uses the country name', () async {
      Map<String, String?> shipping =
          billingDetailsFixture().getShippingAddressStripe();

      expect(shipping["name"], "Jane, Doe");
      expect(shipping["line1"], "1 Gym Street");
      expect(shipping["country"], "United States");
    });

    nyTest('fromWpMeta splits billing_ and shipping_ meta apart', () async {
      BillingDetails details = BillingDetails();

      await details.fromWpMeta({
        "billing_first_name": "Jane",
        "billing_last_name": "Doe",
        "billing_address_1": "1 Gym Street",
        "billing_city": "Birmingham",
        "billing_postcode": "B1 1AA",
        "billing_email": "jane@example.com",
        "shipping_first_name": "John",
        "shipping_last_name": "Roe",
        "shipping_city": "Leeds",
      });

      expect(details.billingAddress!.firstName, "Jane");
      expect(details.billingAddress!.city, "Birmingham");
      expect(details.billingAddress!.emailAddress, "jane@example.com");
      expect(details.shippingAddress!.firstName, "John");
      expect(details.shippingAddress!.city, "Leeds");
      // No country meta, so no country lookup happened.
      expect(details.shippingAddress!.customerCountry, isNull);
    });
  });

  nyGroup('User', () {
    nyTest('round trips through json', () async {
      User user = User.fromUserAuthResponse(userId: "42", token: "abc123");

      User restored = User.fromJson(user.toJson());

      expect(restored.userId, "42");
      expect(restored.token, "abc123");
      expect(user.toJson(), {"token": "abc123", "user_id": "42"});
    });

    nyTest('saves into the same slot Auth reads', () async {
      // Changing this key would sign every installed user out.
      expect(User.key, StorageKeysConfig.authUser);
      expect(User.key, "DEFAULT_SP_USER");
    });

    nyTest('an empty user has no token', () async {
      User user = User();

      expect(user.token, isNull);
      expect(user.userId, isNull);
      expect(user.isAdmin, isNull);
    });

    nyTest('fromJson can be applied to an existing instance', () async {
      User user = User();
      user.fromJson({"token": "t", "user_id": "1"});

      expect(user.token, "t");
      expect(user.userId, "1");
    });
  });

  nyGroup('PaymentType', () {
    nyTest('keeps everything the checkout page renders', () async {
      PaymentType paymentType = paymentTypeFixture(id: 4, name: "PayPal");

      expect(paymentType.id, 4);
      expect(paymentType.name, "PayPal");
      expect(paymentType.desc, "Debit or Credit Card");
      expect(paymentType.assetImage, "dark_powered_by_stripe.png");
      expect(paymentType.pay, isA<Function>());
    });
  });
}
