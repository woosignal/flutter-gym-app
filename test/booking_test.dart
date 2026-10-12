import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:woosignal/models/response/order.dart';
import 'package:woosignal/models/response/product.dart';

import 'package:flutter_app/app/events/add_to_cart_event.dart';
import 'package:flutter_app/app/models/cart.dart';
import 'package:flutter_app/app/models/cart_line_item.dart';
import 'package:flutter_app/app/models/checkout_session.dart';
import 'package:flutter_app/bootstrap/helpers.dart';

import 'fixtures.dart';
import 'harness.dart';

/// Booking a class is the app's whole point: pick a day, pick a class, and the
/// order that comes out has to say which day it was for.
///
/// The class metadata lives on the WooCommerce product (`class_time`,
/// `instructor`, `gym`, `weekly`, `dates_no_classes`, `max_participants`) and
/// these helpers are what read it back.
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

  nyGroup('class metadata', () {
    nyTest('reads the class time off the product', () async {
      Product gymClass = gymClassFixture(classTime: "2026-09-01 07:30:00");

      expect(getClassTimeFromProduct(gymClass), DateTime(2026, 9, 1, 7, 30));
      expect(gymClass.classTime, DateTime(2026, 9, 1, 7, 30));
    });

    nyTest('reads the instructor, gym and participant cap', () async {
      Product gymClass = gymClassFixture(
          instructor: "Alex", gym: "Downtown", maxParticipants: "12");

      expect(getInstructorFromProduct(gymClass), "Alex");
      expect(getGymFromOrder(gymClass), "Downtown");
      expect(getParticipantsFromProduct(gymClass), "12");
      expect(gymClass.instructor, "Alex");
      expect(gymClass.gym, "Downtown");
      expect(gymClass.participants, "12");
    });

    nyTest('a product with no class meta reports empty strings', () async {
      Product product = gymClassFixture();
      // A plain WooCommerce product carries none of the gym meta.
      Product plain = Product.fromJson({
        ...product.toJson(),
        "meta_data": [],
        "sale_price": "",
        "weight": "",
        "dimensions": {"length": "", "width": "", "height": ""},
      });

      expect(getInstructorFromProduct(plain), "");
      expect(getGymFromOrder(plain), "");
      expect(getParticipantsFromProduct(plain), "");
      expect(getDatesNoClasses(plain), isEmpty);
      expect(isRecurringFromProduct(plain), isFalse);
    });

    nyTest('a weekly class is recurring', () async {
      expect(gymClassFixture(weekly: true).isRecurring, isTrue);
      expect(gymClassFixture(weekly: false).isRecurring, isFalse);
    });

    nyTest('dates with no classes are parsed from the pipe separated meta',
        () async {
      Product gymClass = gymClassFixture(
          datesNoClasses: ["2026-09-08", "2026-09-15"]);

      expect(gymClass.datesNoClasses,
          [DateTime(2026, 9, 8), DateTime(2026, 9, 15)]);
    });

    nyTest('an empty dates_no_classes meta yields no dates', () async {
      expect(gymClassFixture(datesNoClasses: const []).datesNoClasses, isEmpty);
    });
  });

  nyGroup('availability', () {
    nyTest('a class runs on a day that is not blocked out', () async {
      Product gymClass = gymClassFixture(datesNoClasses: ["2026-09-08"]);

      expect(
          checkIfProductIsAvailableOnDate(gymClass, DateTime(2026, 9, 1)), isTrue);
    });

    nyTest('a class does not run on a blocked out day', () async {
      Product gymClass = gymClassFixture(datesNoClasses: ["2026-09-08"]);

      expect(checkIfProductIsAvailableOnDate(gymClass, DateTime(2026, 9, 8)),
          isFalse);
    });

    nyTest('the blocked out check ignores the time of day', () async {
      Product gymClass = gymClassFixture(datesNoClasses: ["2026-09-08"]);

      expect(
          checkIfProductIsAvailableOnDate(
              gymClass, DateTime(2026, 9, 8, 23, 59)),
          isFalse);
    });

    nyTest('isSameDate compares the calendar day only', () async {
      expect(DateTime(2026, 9, 1, 7, 30).isSameDate(DateTime(2026, 9, 1, 19, 0)),
          isTrue);
      expect(DateTime(2026, 9, 1).isSameDate(DateTime(2026, 9, 2)), isFalse);
      expect(DateTime(2026, 9, 1).isSameDate(DateTime(2025, 9, 1)), isFalse);
    });

    nyTest('isPastClass is true from midnight today onwards', () async {
      // The name is misleading: it answers "is this day still bookable", i.e.
      // is it after last midnight.
      DateTime now = DateTime.now();

      expect(isPastClass(now.add(Duration(days: 1))), isTrue);
      expect(isPastClass(now.subtract(Duration(days: 1))), isFalse);
      expect(isPastClass(DateTime(now.year, now.month, now.day)), isFalse);
    });

    nyTest('a product created in the last two days is new', () async {
      DateTime yesterday = DateTime.now().subtract(Duration(hours: 12));
      Product recent =
          gymClassFixture(dateCreatedGmt: yesterday.toIso8601String());
      Product old = gymClassFixture(dateCreatedGmt: "2020-01-01T00:00:00");

      expect(recent.isNew, isTrue);
      expect(old.isNew, isFalse);
    });

    nyTest('a product with no creation date is not new', () async {
      expect(gymClassFixture(dateCreatedGmt: null).isNew, isFalse);
    });
  });

  nyGroup('date formatting', () {
    nyTest('formats the day, time and booking date', () async {
      DateTime day = DateTime(2026, 9, 1, 7, 30);

      // formatToDateTime is what becomes the order's `booking_date`.
      expect(formatToDateTime(day), "2026-09-01");
      expect(formatToTime(day), "07:30");
      expect(formatToDay(day), "Tuesday");
    });

    nyTest('formats the time straight off a product', () async {
      expect(
          formatToTimeFromProduct(gymClassFixture(classTime: "2026-09-01 18:05:00")),
          "18:05");
    });

    nyTest('parseDateTime round trips an ISO string', () async {
      expect(parseDateTime("2026-09-01 07:30:00"), DateTime(2026, 9, 1, 7, 30));
    });
  });

  nyGroup('orders read back the booking', () {
    nyTest('the class time, instructor and gym come off the order meta',
        () async {
      Order order = orderFixture(
          classTime: "2026-09-01 07:30:00",
          instructor: "Alex",
          gym: "Downtown");

      expect(order.classTime, DateTime(2026, 9, 1, 7, 30));
      expect(order.instructor, "Alex");
      expect(order.gym, "Downtown");
      expect(order.formattedTime, "07:30");
    });

    nyTest('an order with no class meta falls back gracefully', () async {
      Order order = Order.fromJson({"id": 1, "total": "0.00"});

      expect(OrderHelper.getInstructorFromOrder(order), "");
      expect(OrderHelper.getGymFromOrder(order), "");
      // No class_time meta - the helper answers "now" rather than throwing.
      expect(OrderHelper.getClassTimeFromOrder(order), isA<DateTime>());
    });

    nyTest('formattedDate reads like a gym timetable entry', () async {
      expect(orderFixture(classTime: "2026-09-01 07:30:00").formattedDate,
          "Tue 1st Sep");
      expect(orderFixture(classTime: "2026-09-02 07:30:00").formattedDate,
          "Wed 2nd Sep");
      expect(orderFixture(classTime: "2026-09-03 07:30:00").formattedDate,
          "Thu 3rd Sep");
      expect(orderFixture(classTime: "2026-09-04 07:30:00").formattedDate,
          "Fri 4th Sep");
    });

    nyTest('ordinals handle the teens and the twenties', () async {
      expect(OrderHelper.addOrdinal(1), "1st");
      expect(OrderHelper.addOrdinal(2), "2nd");
      expect(OrderHelper.addOrdinal(3), "3rd");
      expect(OrderHelper.addOrdinal(4), "4th");
      expect(OrderHelper.addOrdinal(11), "11th");
      expect(OrderHelper.addOrdinal(12), "12th");
      expect(OrderHelper.addOrdinal(13), "13th");
      expect(OrderHelper.addOrdinal(21), "21st");
      expect(OrderHelper.addOrdinal(22), "22nd");
      expect(OrderHelper.addOrdinal(23), "23rd");
      expect(OrderHelper.addOrdinal(31), "31st");
    });
  });

  nyGroup('AddToCartEvent', () {
    /// Fire the booking event and swallow the navigation it ends with.
    ///
    /// The listener finishes with an un-awaited
    /// `routeTo(CheckoutConfirmationPage.path)`, which needs a live navigator -
    /// so it fails as an *unhandled* async error rather than one a `try` could
    /// catch. `runZonedGuarded` is what contains it. Everything under test
    /// happens before that line, so the cart and session are already correct.
    /// Navigation itself is covered in routing_test.dart.
    Future<void> book(Product gymClass, DateTime day) async {
      Completer<void> fired = Completer<void>();
      runZonedGuarded(() async {
        await event<AddToCartEvent>(data: {"gym_class": gymClass, "day": day});
        if (!fired.isCompleted) fired.complete();
      }, (error, stack) {
        if (!fired.isCompleted) fired.complete();
      });
      await fired.future;
    }

    nyTest('puts the class in the cart with its booking meta', () async {
      Product gymClass = gymClassFixture(
          classTime: "2026-09-01 07:30:00",
          instructor: "Alex",
          gym: "Downtown");

      await book(gymClass, DateTime(2026, 9, 14));

      List<CartLineItem> cart = await Cart.getInstance.getCart();
      expect(cart, hasLength(1));
      expect(cart.first.productId, 101);
      expect(cart.first.quantity, 1);

      Map<String?, dynamic> meta = {
        for (var m in cart.first.appMetaData) m["key"]: m["value"],
      };
      expect(meta["instructor"], "Alex");
      expect(meta["gym"], "Downtown");
      // The chosen day, at the class's own time of day.
      expect(meta["class_time"], "2026-09-14 07:30");
    });

    nyTest('records the day the customer picked on the session', () async {
      await book(gymClassFixture(), DateTime(2026, 9, 14));

      // This is what becomes the order's `booking_date`.
      expect(CheckoutSession.getInstance.eventDay, "2026-09-14");
      expect(CheckoutSession.getInstance.billingDetails, isNotNull);
    });

    nyTest('a gym cart only ever holds one class', () async {
      await book(gymClassFixture(id: 101), DateTime(2026, 9, 14));
      await book(
          gymClassFixture(id: 202, name: "Evening Yoga"), DateTime(2026, 9, 15));

      List<CartLineItem> cart = await Cart.getInstance.getCart();
      expect(cart, hasLength(1));
      expect(cart.first.productId, 202);
      expect(CheckoutSession.getInstance.eventDay, "2026-09-15");
    });

    nyTest('reuses a saved billing address for both sides', () async {
      CheckoutSession.getInstance.initSession();
      CheckoutSession.getInstance.billingDetails!.billingAddress =
          customerAddressFixture(firstName: "Jane");
      await CheckoutSession.getInstance.saveBillingAddress();

      await book(gymClassFixture(), DateTime(2026, 9, 14));

      expect(
          CheckoutSession.getInstance.billingDetails!.billingAddress!.firstName,
          "Jane");
      expect(
          CheckoutSession.getInstance.billingDetails!.shippingAddress!.firstName,
          "Jane");
    });
  });
}
