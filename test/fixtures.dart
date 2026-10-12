import 'package:woosignal/models/meta_data.dart' as ws_meta;
import 'package:woosignal/models/response/coupon.dart';
import 'package:woosignal/models/response/order.dart';
import 'package:woosignal/models/response/product.dart';
import 'package:woosignal/models/response/shipping_method.dart';
import 'package:woosignal/models/response/tax_rate.dart';
import 'package:woosignal/models/response/woosignal_app.dart';

import 'package:flutter_app/app/models/billing_details.dart';
import 'package:flutter_app/app/models/cart.dart';
import 'package:flutter_app/app/models/cart_line_item.dart';
import 'package:flutter_app/app/models/checkout_session.dart';
import 'package:flutter_app/app/models/customer_address.dart';
import 'package:flutter_app/app/models/customer_country.dart';
import 'package:flutter_app/app/models/default_shipping.dart';
import 'package:flutter_app/app/models/payment_type.dart';
import 'package:flutter_app/app/models/shipping_type.dart';
import 'package:flutter_app/bootstrap/app_helper.dart';

/// Fixtures for the WooGym test suite.
///
/// The `woosignal` and `wp_json_api` SDKs drive their own Dio clients, so
/// `NyMockApi` cannot intercept them and nothing here fakes a network call.
/// Instead the suite seeds the two singletons the app reads from -
/// `AppHelper.instance.appConfig` and `CheckoutSession.getInstance` - plus the
/// cart in `NyStorage`, and drives the pure logic directly.

/// A WooSignal app config with everything the checkout path reads.
///
/// Defaults mirror the shipped template: USD, WP login on, shipping on, coupons
/// on, all three gateways enabled.
WooSignalApp appConfigFixture({
  String appName = "WooGym",
  String currencyCode = "usd",
  String currencySymbol = "\$",
  int wpLoginEnabled = 1,
  int disableShipping = 0,
  int productPricesIncludeTax = 1,
  bool couponEnabled = true,
  bool stripeEnabled = true,
  bool codEnabled = true,
  bool paypalEnabled = true,
  Map<String, dynamic>? themeColors,
}) {
  WooSignalApp app = WooSignalApp(
    appName: appName,
    appTermsLink: "https://woosignal.com/terms",
    appPrivacyLink: "https://woosignal.com/privacy",
    wpLoginEnabled: wpLoginEnabled,
    wpLoginBaseUrl: "https://mywoocommercestore.com",
    wpLoginWpApiPath: "wp-json",
    disableShipping: disableShipping,
    productPricesIncludeTax: productPricesIncludeTax,
    couponEnabled: couponEnabled,
    stripeEnabled: stripeEnabled,
    codEnabled: codEnabled,
    paypalEnabled: paypalEnabled,
    currencyMeta: CurrencyMeta(
      code: currencyCode,
      symbol: currencySymbol,
      symbolNative: currencySymbol,
      name: "US Dollar",
      decimalDigits: 2,
    ),
  );
  app.themeColors = themeColors;
  return app;
}

/// Seed [AppHelper.instance.appConfig] and hand the config back.
WooSignalApp seedAppConfig({WooSignalApp? app}) {
  WooSignalApp config = app ?? appConfigFixture();
  AppHelper.instance.appConfig = config;
  return config;
}

/// Drop the seeded app config again.
///
/// `AppHelper` is a singleton, so a test that seeds it leaks into the next one
/// unless this runs in a tearDown.
void clearAppConfig() {
  AppHelper.instance.appConfig = null;
}

/// The exact theme colour map `WoosignalProvider.setup()` seeds before the
/// remote config arrives.
Map<String, dynamic> stubThemeColors() => {
      'light': {
        'background': '0xFFFFFFFF',
        'primary_text': '0xFF000000',
        'button_background': '0xFF529cda',
        'button_text': '0xFFFFFFFF',
        'app_bar_background': '0xFFFFFFFF',
        'app_bar_text': '0xFF3a3d40',
      },
      'dark': {
        'background': '0xFF212121',
        'primary_text': '0xFFE1E1E1',
        'button_background': '0xFFFFFFFF',
        'button_text': '0xFF232c33',
        'app_bar_background': '0xFF2C2C2C',
        'app_bar_text': '0xFFFFFFFF',
      }
    };

/// Clear both checkout singletons and the persisted cart.
///
/// `Cart` and `CheckoutSession` are process-wide singletons, so a test that
/// leaves either populated leaks into the next one.
Future<void> resetCheckout() async {
  CheckoutSession.getInstance.clear();
  await Cart.getInstance.clear();
}

/// A `gym_class` product.
///
/// [classTime] is written to the `class_time` meta the booking helpers read;
/// [weekly] to `weekly`; [datesNoClasses] to the pipe separated
/// `dates_no_classes`.
Product gymClassFixture({
  int id = 101,
  String name = "Morning HIIT",
  String price = "12.50",
  String? classTime = "2026-09-01 07:30:00",
  String instructor = "Alex",
  String gym = "Downtown",
  String maxParticipants = "12",
  bool weekly = true,
  List<String> datesNoClasses = const [],
  String taxStatus = "taxable",
  List<Map<String, dynamic>> categories = const [],
  List<String> imageUrls = const [],
  String? dateCreatedGmt,
}) {
  List<Map<String, dynamic>> meta = [
    {"id": 1, "key": "instructor", "value": instructor},
    {"id": 2, "key": "gym", "value": gym},
    {"id": 3, "key": "max_participants", "value": maxParticipants},
    {"id": 4, "key": "weekly", "value": weekly ? "1" : "0"},
    {"id": 5, "key": "dates_no_classes", "value": datesNoClasses.join("|")},
  ];
  if (classTime != null) {
    meta.add({"id": 6, "key": "class_time", "value": classTime});
  }

  return Product.fromJson({
    "id": id,
    "name": name,
    "slug": "morning-hiit",
    "permalink": "https://mywoocommercestore.com/product/morning-hiit",
    "type": "gym_class",
    "status": "publish",
    "featured": false,
    "catalog_visibility": "visible",
    "description": "<p>A class</p>",
    "short_description": "A class",
    "sku": "GYM-1",
    "price": price,
    "regular_price": price,
    "sale_price": "",
    "price_html": price,
    "on_sale": false,
    "purchasable": true,
    "total_sales": 0,
    "virtual": true,
    "downloadable": false,
    "downloads": [],
    "download_limit": -1,
    "download_expiry": -1,
    "external_url": "",
    "button_text": "",
    "tax_status": taxStatus,
    "tax_class": "",
    "manage_stock": false,
    "stock_quantity": null,
    "stock_status": "instock",
    "backorders": "no",
    "backorders_allowed": false,
    "backordered": false,
    "sold_individually": false,
    "weight": "",
    "dimensions": {"length": "", "width": "", "height": ""},
    "shipping_required": false,
    "shipping_taxable": false,
    "shipping_class": "",
    "shipping_class_id": 0,
    "reviews_allowed": true,
    "average_rating": "0.00",
    "rating_count": 0,
    "related_ids": [],
    "upsell_ids": [],
    "cross_sell_ids": [],
    "parent_id": 0,
    "purchase_note": "",
    "categories": categories,
    "tags": [],
    "images": [
      for (var url in imageUrls) {"id": 1, "src": url, "name": "", "alt": ""}
    ],
    "attributes": [],
    "default_attributes": [],
    "variations": [],
    "grouped_products": [],
    "menu_order": 0,
    "date_created": dateCreatedGmt,
    "date_created_gmt": dateCreatedGmt,
    "meta_data": meta,
  });
}

/// A WooCommerce order carrying the gym meta the dashboard reads back.
Order orderFixture({
  int id = 900,
  String total = "12.50",
  String className = "Morning HIIT",
  String classTime = "2026-09-01 07:30:00",
  String instructor = "Alex",
  String gym = "Downtown",
  String dateCreated = "2026-08-20T10:00:00",
}) {
  return Order.fromJson({
    "id": id,
    "number": "$id",
    "status": "processing",
    "currency": "USD",
    "date_created": dateCreated,
    "total": total,
    "line_items": [
      {
        "id": 1,
        "name": className,
        "product_id": 101,
        "quantity": 1,
        "subtotal": total,
        "total": total,
        // LineItems.fromJson casts both of these without a null guard.
        "taxes": [],
        "meta_data": [],
      }
    ],
    "meta_data": [
      {"id": 1, "key": "class_time", "value": classTime},
      {"id": 2, "key": "instructor", "value": instructor},
      {"id": 3, "key": "gym", "value": gym},
    ],
  });
}

/// A cart line item in the shape `AddToCartEvent` writes.
CartLineItem cartLineItemFixture({
  String name = "Morning HIIT",
  int productId = 101,
  int quantity = 1,
  String subtotal = "12.50",
  String? total,
  String taxStatus = "taxable",
  bool onSale = false,
  int? variationId,
  List<Map<String?, dynamic>> appMetaData = const [],
  List<Category>? categories,
}) {
  CartLineItem item = CartLineItem(
    name: name,
    productId: productId,
    variationId: variationId,
    quantity: quantity,
    subtotal: subtotal,
    total: total ?? subtotal,
    taxStatus: taxStatus,
    onSale: onSale,
    categories: categories ?? [],
  );
  item.appMetaData = List<Map<String?, dynamic>>.from(appMetaData);
  return item;
}

/// A complete address that passes `hasMissingFields()`.
CustomerAddress customerAddressFixture({
  String firstName = "Jane",
  String lastName = "Doe",
  String addressLine = "1 Gym Street",
  String city = "Birmingham",
  String postalCode = "B1 1AA",
  String emailAddress = "jane@example.com",
  String phoneNumber = "+1 123 456 7890",
  String countryCode = "US",
  String countryName = "United States",
  String? stateCode = "US:AL",
  String? stateName = "Alabama",
}) {
  return CustomerAddress(
    firstName: firstName,
    lastName: lastName,
    addressLine: addressLine,
    city: city,
    postalCode: postalCode,
    emailAddress: emailAddress,
    phoneNumber: phoneNumber,
    customerCountry: CustomerCountry(
      countryCode: countryCode,
      name: countryName,
      state: stateCode == null
          ? null
          : DefaultShippingState(code: stateCode, name: stateName),
    ),
  );
}

/// Billing details with the same address on both sides.
BillingDetails billingDetailsFixture({CustomerAddress? address}) {
  CustomerAddress customerAddress = address ?? customerAddressFixture();
  BillingDetails billingDetails = BillingDetails();
  billingDetails.billingAddress = customerAddress;
  billingDetails.shippingAddress = customerAddress;
  return billingDetails;
}

/// A payment type whose `pay` is a no-op, so a test never starts a real
/// checkout.
PaymentType paymentTypeFixture({int id = 1, String name = "Stripe"}) =>
    PaymentType(
      id: id,
      name: name,
      desc: "Debit or Credit Card",
      assetImage: "dark_powered_by_stripe.png",
      pay: (context, {taxRate}) async {},
    );

/// A flat rate shipping selection.
ShippingType flatRateFixture({String cost = "5.00", bool taxable = false}) =>
    ShippingType(
      methodId: "flat_rate",
      cost: cost,
      minimumValue: "0",
      object: FlatRate(
        id: 1,
        title: "Flat rate",
        methodId: "flat_rate",
        cost: cost,
        taxable: taxable,
      ),
    );

TaxRate taxRateFixture({
  String rate = "20.0000",
  String name = "VAT",
  String country = "US",
  String? state = "AL",
  String? postcode = "B1 1AA",
}) =>
    TaxRate(
      id: 1,
      country: country,
      state: state,
      postcode: postcode,
      rate: rate,
      name: name,
      shipping: true,
    );

Coupon couponFixture({
  String code = "SAVE10",
  String discountType = "percent",
  String amount = "10",
  List<int> productIds = const [],
  List<int> excludedProductIds = const [],
  List<int> productCategories = const [],
  List<int> excludedProductCategories = const [],
  bool excludeSaleItems = false,
}) =>
    Coupon(
      id: 1,
      code: code,
      amount: amount,
      discountType: discountType,
      productIds: productIds,
      excludedProductIds: excludedProductIds,
      productCategories: productCategories,
      excludedProductCategories: excludedProductCategories,
      excludeSaleItems: excludeSaleItems,
      minimumAmount: "0",
      maximumAmount: "0",
      emailRestrictions: const [],
      usedBy: const [],
      usageCount: 0,
    );

/// A product category, for the coupon category rules.
Category categoryFixture(int id, [String name = "Classes"]) =>
    Category(id, name, name.toLowerCase());

/// Convenience for building the `MetaData` list a product carries.
ws_meta.MetaData productMeta(String key, String value) =>
    ws_meta.MetaData(key: key, value: value);
