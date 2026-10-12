import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:flutter_app/app/models/cart.dart';
import 'package:flutter_app/bootstrap/helpers.dart';
import 'fixtures.dart';
import 'harness.dart';

/// Unit tests for the pure helpers in lib/bootstrap/helpers.dart.
///
/// `strCal` is on the checkout path - it evaluates the WooCommerce shipping
/// cost formula ("10 + [qty] * 2" and friends), so its arithmetic is covered
/// here.
void main() {
  NyTest.init();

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

  nyGroup('strCal', () {
    nyTest('returns 0 for an empty sum', () async {
      expect(strCal(sum: ""), 0);
    });

    nyTest('evaluates addition and multiplication', () async {
      expect(strCal(sum: "10 + 5"), 15.0);
      expect(strCal(sum: "3 * 4"), 12.0);
      expect(strCal(sum: "10 + 3 * 2"), 16.0);
    });

    nyTest('evaluates decimals and parentheses', () async {
      expect(strCal(sum: "(2 + 3) * 1.5"), 7.5);
      expect(strCal(sum: "9.99 * 2"), closeTo(19.98, 0.001));
    });
  });

  nyGroup('isNumeric', () {
    nyTest('recognises numbers and rejects everything else', () async {
      expect(isNumeric("12.50"), isTrue);
      expect(isNumeric("-3"), isTrue);
      expect(isNumeric("abc"), isFalse);
      expect(isNumeric(null), isFalse);
    });
  });

  nyGroup('parseWcPrice', () {
    nyTest('parses what WooCommerce sends and never returns null', () async {
      expect(parseWcPrice("12.50"), 12.5);
      expect(parseWcPrice("0"), 0);
      expect(parseWcPrice("-3.25"), -3.25);
      // WooCommerce sends "" for a product with no sale price.
      expect(parseWcPrice(""), 0);
      expect(parseWcPrice(null), 0);
      expect(parseWcPrice("not a price"), 0);
    });
  });

  nyGroup('Currency formatting', () {
    nyTest('formats a double in the store currency', () async {
      expect(formatDoubleCurrency(total: 12.5), "\$12.50");
      expect(formatDoubleCurrency(total: 0), "\$0.00");
      expect(formatDoubleCurrency(total: 1234.5), "\$1,234.50");
    });

    nyTest('formats a price string, treating empty as zero', () async {
      expect(formatStringCurrency(total: "12.50"), "\$12.50");
      expect(formatStringCurrency(total: ""), "\$0.00");
      expect(formatStringCurrency(total: null), "\$0.00");
    });

    nyTest('the toMoney extension is the same thing', () async {
      expect("12.50".toMoney(), formatStringCurrency(total: "12.50"));
    });

    nyTest('uses the symbol the store is configured with', () async {
      seedAppConfig(
          app: appConfigFixture(currencyCode: "gbp", currencySymbol: "\u00a3"));

      expect(formatDoubleCurrency(total: 12.5), "\u00a312.50");
    });
  });

  nyGroup('workoutSaleDiscount', () {
    nyTest('reports the percentage off, rounded', () async {
      expect(
          workoutSaleDiscount(salePrice: "50.00", priceBefore: "100.00"), "50");
      expect(
          workoutSaleDiscount(salePrice: "75.00", priceBefore: "100.00"), "25");
      expect(workoutSaleDiscount(salePrice: "9.99", priceBefore: "19.99"), "50");
    });
  });

  nyGroup('String helpers', () {
    nyTest('parseHtmlString strips the markup a product description carries',
        () async {
      expect(parseHtmlString("<p>A <strong>great</strong> class</p>"),
          "A great class");
      expect(parseHtmlString(""), "");
    });

    nyTest('truncateString cuts long text and leaves short text alone',
        () async {
      expect(truncateString("Morning HIIT", 7), "Morning...");
      expect(truncateString("Yoga", 20), "Yoga");
    });
  });

  nyGroup('Shipping cost formulas', () {
    nyTest('an empty formula costs nothing', () async {
      expect(await workoutShippingCostWC(sum: ""), 0);
      expect(await workoutShippingCostWC(sum: null), 0);
    });

    nyTest('a flat number is taken as is', () async {
      expect(await workoutShippingCostWC(sum: "4.99"), closeTo(4.99, 0.001));
    });

    nyTest('[qty] is replaced with the total items in the cart', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(quantity: 3));

      expect(await workoutShippingCostWC(sum: "2 * [qty]"), 6.0);
    });

    nyTest('a percentage fee is worked out against the cart subtotal',
        () async {
      await Cart.getInstance.addToCart(
          cartLineItem: cartLineItemFixture(subtotal: "100.00", quantity: 1));

      expect(await workoutShippingCostWC(sum: '[fee percent="10"]'),
          closeTo(10.0, 0.001));
    });

    nyTest('a minimum fee wins when the percentage falls under it', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(subtotal: "10.00"));

      expect(
          await workoutShippingCostWC(sum: '[fee percent="10" min_fee="5"]'),
          closeTo(5.0, 0.001));
    });

    nyTest('a maximum fee caps the percentage', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(subtotal: "1000.00"));

      expect(
          await workoutShippingCostWC(sum: '[fee percent="10" max_fee="20"]'),
          closeTo(20.0, 0.001));
    });

    nyTest('the shipping class variant takes the cart it is given', () async {
      expect(
          await workoutShippingClassCostWC(
              sum: "2 * [qty]",
              cartLineItem: [cartLineItemFixture(quantity: 4)]),
          8.0);
      expect(await workoutShippingClassCostWC(sum: ""), 0);
    });
  });

  nyGroup('Default shipping data', () {
    nyTest('the bundled country list loads and finds a country', () async {
      expect(await findCountryMetaForShipping("US"), isNotNull);
      expect((await findCountryMetaForShipping("US"))!.country, isNotNull);
      expect(await findCountryMetaForShipping("ZZ"), isNull);
    });

    nyTest('a state can be found by its country prefixed code', () async {
      var shipping = await findCountryMetaForShipping("US");

      expect(findDefaultShippingStateByCode(shipping!, "US:AL"), isNotNull);
      expect(findDefaultShippingStateByCode(shipping, "US:ZZ"), isNull);
    });
  });
}
