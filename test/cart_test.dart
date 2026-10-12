import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';

import 'package:flutter_app/app/models/cart.dart';
import 'package:flutter_app/app/models/cart_line_item.dart';
import 'package:flutter_app/app/models/checkout_session.dart';
import 'package:flutter_app/app/models/customer_address.dart';
import 'package:flutter_app/config/storage_keys.dart';

import 'fixtures.dart';
import 'harness.dart';

/// The cart and the checkout session are the two singletons every price the
/// customer sees is derived from, and the cart is persisted, so its shape is a
/// storage contract as well.
void main() {
  NyTest.init();

  nySetUpAll(() async {
    await bootTestApp();
  });

  nySetUp(() {
    seedAppConfig();
  });

  nyTearDown(() async {
    await resetCheckout();
  });

  nyGroup('Cart contents', () {
    nyTest('starts empty', () async {
      expect(await Cart.getInstance.getCart(), isEmpty);
    });

    nyTest('persists a line item to CART_SESSION and reads it back', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(quantity: 2));

      // The cart lives under the same key an installed app already uses.
      expect(await NyStorage.read(StorageKeysConfig.cart), isNotNull);

      List<CartLineItem> cart = await Cart.getInstance.getCart();
      expect(cart, hasLength(1));
      expect(cart.first.name, "Morning HIIT");
      expect(cart.first.quantity, 2);
      expect(cart.first.subtotal, "12.50");
    });

    nyTest('adding the same product replaces the existing line', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(quantity: 1));
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(quantity: 5));

      List<CartLineItem> cart = await Cart.getInstance.getCart();
      expect(cart, hasLength(1));
      expect(cart.first.quantity, 5);
    });

    nyTest('a different product is added alongside', () async {
      await Cart.getInstance.addToCart(cartLineItem: cartLineItemFixture());
      await Cart.getInstance.addToCart(
          cartLineItem:
              cartLineItemFixture(name: "Evening Yoga", productId: 202));

      expect(await Cart.getInstance.getCart(), hasLength(2));
    });

    nyTest('the same variation replaces, a different one is added', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(variationId: 1));
      await Cart.getInstance.addToCart(
          cartLineItem: cartLineItemFixture(variationId: 1, quantity: 4));

      expect(await Cart.getInstance.getCart(), hasLength(1));
      expect((await Cart.getInstance.getCart()).first.quantity, 4);

      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(variationId: 2));

      expect(await Cart.getInstance.getCart(), hasLength(2));
    });

    nyTest('updateQuantity adds to the matching line only', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(quantity: 1));
      await Cart.getInstance.addToCart(
          cartLineItem:
              cartLineItemFixture(name: "Evening Yoga", productId: 202));

      await Cart.getInstance.updateQuantity(
          cartLineItem: cartLineItemFixture(), incrementQuantity: 2);

      List<CartLineItem> cart = await Cart.getInstance.getCart();
      expect(cart.firstWhere((c) => c.productId == 101).quantity, 3);
      expect(cart.firstWhere((c) => c.productId == 202).quantity, 1);
    });

    nyTest('updateQuantity never takes a line below one', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(quantity: 1));

      await Cart.getInstance.updateQuantity(
          cartLineItem: cartLineItemFixture(), incrementQuantity: -1);

      expect((await Cart.getInstance.getCart()).first.quantity, 1);
    });

    nyTest('removeCartItemForIndex drops just that line', () async {
      await Cart.getInstance.addToCart(cartLineItem: cartLineItemFixture());
      await Cart.getInstance.addToCart(
          cartLineItem:
              cartLineItemFixture(name: "Evening Yoga", productId: 202));

      await Cart.getInstance.removeCartItemForIndex(index: 0);

      List<CartLineItem> cart = await Cart.getInstance.getCart();
      expect(cart, hasLength(1));
      expect(cart.first.productId, 202);
    });

    nyTest('clear empties the stored cart', () async {
      await Cart.getInstance.addToCart(cartLineItem: cartLineItemFixture());

      await Cart.getInstance.clear();

      expect(await Cart.getInstance.getCart(), isEmpty);
      expect(await NyStorage.read(StorageKeysConfig.cart), isNull);
    });

    nyTest('cartShortDesc lists quantity and name', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(quantity: 2));
      await Cart.getInstance.addToCart(
          cartLineItem:
              cartLineItemFixture(name: "Evening Yoga", productId: 202));

      expect(await Cart.getInstance.cartShortDesc(),
          "2 x | Morning HIIT,1 x | Evening Yoga");
    });
  });

  nyGroup('Cart totals', () {
    nyTest('sums the line totals by quantity', () async {
      await Cart.getInstance.addToCart(
          cartLineItem:
              cartLineItemFixture(quantity: 2, subtotal: "12.50", total: "12.50"));

      expect(await Cart.getInstance.getTotal(), "25.00");
      expect(await Cart.getInstance.getSubtotal(), "25.00");
    });

    nyTest('formats to the store currency on request', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(subtotal: "12.50"));

      expect(await Cart.getInstance.getTotal(withFormat: true), "\$12.50");
      expect(await Cart.getInstance.getSubtotal(withFormat: true), "\$12.50");
    });

    nyTest('an empty cart totals zero', () async {
      expect(await Cart.getInstance.getTotal(), "0.00");
      expect(await Cart.getInstance.getSubtotal(), "0.00");
    });

    nyTest('a coupon comes off the total but not the subtotal', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(subtotal: "100.00", total: "100.00"));
      CheckoutSession.getInstance.coupon =
          couponFixture(discountType: "percent", amount: "10");

      expect(await Cart.getInstance.getTotal(), "90.00");
      expect(await Cart.getInstance.getSubtotal(), "100.00");
    });
  });

  nyGroup('Coupon discounts', () {
    nyTest('no coupon means no discount', () async {
      await Cart.getInstance.addToCart(cartLineItem: cartLineItemFixture());

      expect(await Cart.getInstance.couponDiscountAmount(), "0");
    });

    nyTest('a percentage discount is taken off the eligible subtotal',
        () async {
      await Cart.getInstance.addToCart(
          cartLineItem: cartLineItemFixture(subtotal: "50.00", quantity: 2));
      CheckoutSession.getInstance.coupon =
          couponFixture(discountType: "percent", amount: "25");

      expect(await Cart.getInstance.couponDiscountAmount(), "25.00");
    });

    nyTest('a fixed cart discount is the flat amount', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(subtotal: "50.00"));
      CheckoutSession.getInstance.coupon =
          couponFixture(discountType: "fixed_cart", amount: "7.50");

      expect(await Cart.getInstance.couponDiscountAmount(), "7.50");
    });

    nyTest('a fixed product discount multiplies by eligible lines', () async {
      await Cart.getInstance.addToCart(cartLineItem: cartLineItemFixture());
      await Cart.getInstance.addToCart(
          cartLineItem:
              cartLineItemFixture(name: "Evening Yoga", productId: 202));
      CheckoutSession.getInstance.coupon =
          couponFixture(discountType: "fixed_product", amount: "2.00");

      expect(await Cart.getInstance.couponDiscountAmount(), "4.00");
    });

    nyTest('an unknown discount type discounts nothing', () async {
      await Cart.getInstance.addToCart(cartLineItem: cartLineItemFixture());
      CheckoutSession.getInstance.coupon =
          couponFixture(discountType: "buy_one_get_one", amount: "5");

      expect(await Cart.getInstance.couponDiscountAmount(), "0");
    });

    nyTest('an excluded product is skipped', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(subtotal: "50.00"));
      CheckoutSession.getInstance.coupon = couponFixture(
          discountType: "percent", amount: "10", excludedProductIds: [101]);

      expect(await Cart.getInstance.couponDiscountAmount(), "0.00");
    });

    nyTest('a coupon limited to other products discounts nothing', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(subtotal: "50.00"));
      CheckoutSession.getInstance.coupon = couponFixture(
          discountType: "percent", amount: "10", productIds: [999]);

      expect(await Cart.getInstance.couponDiscountAmount(), "0.00");
    });

    nyTest('a coupon limited to this product still applies', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(subtotal: "50.00"));
      CheckoutSession.getInstance.coupon = couponFixture(
          discountType: "percent", amount: "10", productIds: [101]);

      expect(await Cart.getInstance.couponDiscountAmount(), "5.00");
    });

    nyTest('a sale item is skipped when the coupon excludes them', () async {
      await Cart.getInstance.addToCart(
          cartLineItem: cartLineItemFixture(subtotal: "50.00", onSale: true));
      CheckoutSession.getInstance.coupon = couponFixture(
          discountType: "percent", amount: "10", excludeSaleItems: true);

      expect(await Cart.getInstance.couponDiscountAmount(), "0.00");
    });

    nyTest('an excluded category is skipped', () async {
      await Cart.getInstance.addToCart(
          cartLineItem: cartLineItemFixture(
              subtotal: "50.00", categories: [categoryFixture(4)]));
      CheckoutSession.getInstance.coupon = couponFixture(
          discountType: "percent",
          amount: "10",
          excludedProductCategories: [4]);

      expect(await Cart.getInstance.couponDiscountAmount(), "0.00");
    });

    nyTest('a required category the item does not have is skipped', () async {
      await Cart.getInstance.addToCart(
          cartLineItem: cartLineItemFixture(
              subtotal: "50.00", categories: [categoryFixture(4)]));
      CheckoutSession.getInstance.coupon = couponFixture(
          discountType: "percent", amount: "10", productCategories: [9]);

      expect(await Cart.getInstance.couponDiscountAmount(), "0.00");
    });

    nyTest('a required category the item does have applies', () async {
      await Cart.getInstance.addToCart(
          cartLineItem: cartLineItemFixture(
              subtotal: "50.00", categories: [categoryFixture(4)]));
      CheckoutSession.getInstance.coupon = couponFixture(
          discountType: "percent", amount: "10", productCategories: [4]);

      expect(await Cart.getInstance.couponDiscountAmount(), "5.00");
    });
  });

  nyGroup('Tax', () {
    nyTest('a cart of untaxed lines pays no tax', () async {
      await Cart.getInstance.addToCart(
          cartLineItem: cartLineItemFixture(taxStatus: "none", subtotal: "100.00"));

      expect(await Cart.getInstance.taxAmount(taxRateFixture(rate: "20")), "0");
    });

    nyTest('an empty cart pays no tax', () async {
      expect(await Cart.getInstance.taxAmount(taxRateFixture(rate: "20")), "0");
    });

    nyTest('a taxable cart is taxed at the rate', () async {
      await Cart.getInstance.addToCart(
          cartLineItem: cartLineItemFixture(subtotal: "100.00", quantity: 2));

      expect(
          await Cart.getInstance.taxAmount(taxRateFixture(rate: "20")), "40.00");
    });

    nyTest('a coupon reduces the taxable base', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(subtotal: "100.00"));
      CheckoutSession.getInstance.coupon =
          couponFixture(discountType: "percent", amount: "50");

      expect(
          await Cart.getInstance.taxAmount(taxRateFixture(rate: "20")), "10.00");
    });

    nyTest('a store whose prices exclude tax taxes only the shipping',
        () async {
      seedAppConfig(app: appConfigFixture(productPricesIncludeTax: 0));
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(subtotal: "100.00"));
      CheckoutSession.getInstance.shippingType =
          flatRateFixture(cost: "10.00", taxable: true);

      expect(
          await Cart.getInstance.taxAmount(taxRateFixture(rate: "20")), "2.00");
    });

    nyTest('taxable shipping is added to the taxed amount', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(subtotal: "100.00"));
      CheckoutSession.getInstance.shippingType =
          flatRateFixture(cost: "10.00", taxable: true);

      expect(
          await Cart.getInstance.taxAmount(taxRateFixture(rate: "20")), "22.00");
    });

    nyTest('non taxable shipping is not taxed', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(subtotal: "100.00"));
      CheckoutSession.getInstance.shippingType =
          flatRateFixture(cost: "10.00", taxable: false);

      expect(
          await Cart.getInstance.taxAmount(taxRateFixture(rate: "20")), "20.00");
    });
  });

  nyGroup('CheckoutSession', () {
    nyTest('initSession gives it billing details and no shipping', () async {
      CheckoutSession.getInstance.initSession();

      expect(CheckoutSession.getInstance.billingDetails, isNotNull);
      expect(CheckoutSession.getInstance.shippingType, isNull);
    });

    nyTest('clear resets every field', () async {
      CheckoutSession session = CheckoutSession.getInstance;
      session.billingDetails = billingDetailsFixture();
      session.shippingType = flatRateFixture();
      session.paymentType = paymentTypeFixture();
      session.coupon = couponFixture();
      session.customerNote = "note";
      session.eventDay = "2026-09-01";

      session.clear();

      expect(session.billingDetails, isNull);
      expect(session.shippingType, isNull);
      expect(session.paymentType, isNull);
      expect(session.coupon, isNull);
      expect(session.customerNote, isNull);
      expect(session.eventDay, isNull);
    });

    nyTest('total is the cart total', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(subtotal: "12.50"));

      expect(await CheckoutSession.getInstance.total(), "12.50");
    });

    nyTest('total adds the selected shipping cost', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(subtotal: "12.50"));
      CheckoutSession.getInstance.shippingType = flatRateFixture(cost: "5.00");

      expect(await CheckoutSession.getInstance.total(), "17.50");
    });

    nyTest('total adds tax when a rate applies', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(subtotal: "100.00", total: "100.00"));

      expect(
          await CheckoutSession.getInstance
              .total(taxRate: taxRateFixture(rate: "20")),
          "120.00");
    });

    nyTest('total can be formatted to the store currency', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(subtotal: "12.50"));

      expect(
          await CheckoutSession.getInstance.total(withFormat: true), "\$12.50");
    });

    nyTest('a shipping type with no method object costs nothing', () async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(subtotal: "12.50"));
      CheckoutSession.getInstance.shippingType =
          flatRateFixture(cost: "5.00")..object = null;

      expect(await CheckoutSession.getInstance.total(), "12.50");
    });
  });

  nyGroup('CheckoutSession address persistence', () {
    nyTest('the billing address survives a save and read', () async {
      CheckoutSession.getInstance.initSession();
      CheckoutSession.getInstance.billingDetails!.billingAddress =
          customerAddressFixture();

      await CheckoutSession.getInstance.saveBillingAddress();

      // The key an installed app already holds.
      expect(await NyStorage.read(StorageKeysConfig.customerBillingDetails),
          isNotNull);

      CustomerAddress? restored =
          await CheckoutSession.getInstance.getBillingAddress();
      expect(restored!.firstName, "Jane");
      expect(restored.customerCountry!.state!.code, "US:AL");
    });

    nyTest('the shipping address survives a save and read', () async {
      CheckoutSession.getInstance.initSession();
      CheckoutSession.getInstance.billingDetails!.shippingAddress =
          customerAddressFixture(firstName: "John", city: "Leeds");

      await CheckoutSession.getInstance.saveShippingAddress();

      CustomerAddress? restored =
          await CheckoutSession.getInstance.getShippingAddress();
      expect(restored!.firstName, "John");
      expect(restored.city, "Leeds");
    });

    nyTest('clearing removes the stored addresses', () async {
      CheckoutSession.getInstance.initSession();
      CheckoutSession.getInstance.billingDetails!.billingAddress =
          customerAddressFixture();
      CheckoutSession.getInstance.billingDetails!.shippingAddress =
          customerAddressFixture();
      await CheckoutSession.getInstance.saveBillingAddress();
      await CheckoutSession.getInstance.saveShippingAddress();

      await CheckoutSession.getInstance.clearBillingAddress();
      await CheckoutSession.getInstance.clearShippingAddress();

      expect(await CheckoutSession.getInstance.getBillingAddress(), isNull);
      expect(await CheckoutSession.getInstance.getShippingAddress(), isNull);
    });

    nyTest('saving a null address is a no-op', () async {
      CheckoutSession.getInstance.initSession();
      CheckoutSession.getInstance.billingDetails!.billingAddress = null;

      await CheckoutSession.getInstance.saveBillingAddress();

      expect(await CheckoutSession.getInstance.getBillingAddress(), isNull);
    });
  });
}
