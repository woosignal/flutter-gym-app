import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:woosignal/models/response/product.dart';

import 'package:flutter_app/app/models/cart.dart';
import 'package:flutter_app/app/models/checkout_session.dart';
import 'package:flutter_app/bootstrap/helpers.dart';
import 'package:flutter_app/resources/pages/book_a_class_page.dart';
import 'package:flutter_app/resources/pages/checkout_confirmation_page.dart';
import 'package:flutter_app/resources/pages/checkout_status_page.dart';
import 'package:flutter_app/resources/pages/landing_page.dart';
import 'package:flutter_app/resources/pages/login_page.dart';
import 'package:flutter_app/resources/pages/not_found_page.dart';
import 'package:flutter_app/resources/pages/profile_page.dart';
import 'package:flutter_app/resources/pages/register_page.dart';
import 'package:flutter_app/resources/widgets/user_class_list_widget.dart';

import 'fixtures.dart';
import 'harness.dart';

/// Every screen a customer can reach, rendered.
///
/// These are deliberately shallow: they prove the page builds with the data it
/// is given and shows the copy the customer acts on. Behaviour that needs a
/// live store is covered by the unit tests instead.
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

  nyGroup('LoginPage', () {
    nyWidgetTest('asks for an email and a password', (tester) async {
      await tester.pumpNyWidgetSimple(LoginPage());
      await settleFrames(tester);

      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Login'), findsOneWidget);
      expect(find.text('Forgotten your password?'), findsOneWidget);
      expect(find.byType(InputField), findsNWidgets(2));
    });

    nyWidgetTest('the password field is obscured', (tester) async {
      await tester.pumpNyWidgetSimple(LoginPage());
      await settleFrames(tester);

      Iterable<InputField> fields =
          tester.widgetList<InputField>(find.byType(InputField));
      expect(fields.where((f) => f.obscureText == true), hasLength(1));
    });

    nyWidgetTest('typing reaches the controller the request reads',
        (tester) async {
      await tester.pumpNyWidgetSimple(LoginPage());
      await settleFrames(tester);

      await tester.enterText(
          find.byType(InputField).first, 'jane@example.com');
      await tester.pump();

      LoginPage page =
          tester.widget<LoginPage>(find.byType(LoginPage));
      expect(page.controller.tfEmailController.text, 'jane@example.com');
    });
  });

  nyGroup('RegisterPage', () {
    nyWidgetTest('asks for a name, an email and a password', (tester) async {
      await tester.pumpNyWidgetSimple(RegisterPage());
      await settleFrames(tester);

      expect(find.text('First Name'), findsOneWidget);
      expect(find.text('Last Name'), findsOneWidget);
      expect(find.text('Email address'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Sign up'), findsOneWidget);
    });

    nyWidgetTest('the terms checkbox starts unticked and can be ticked',
        (tester) async {
      await tester.pumpNyWidgetSimple(RegisterPage());
      await settleFrames(tester);
      RegisterPage page =
          tester.widget<RegisterPage>(find.byType(RegisterPage));

      // RegisterController.validate refuses to submit until this is true.
      expect(page.controller.termsAndConditionsAccepted, isFalse);
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);

      await tester.tap(find.byType(Checkbox));
      await tester.pump();

      expect(page.controller.termsAndConditionsAccepted, isTrue);
    });

    nyWidgetTest('names the store in the terms blurb', (tester) async {
      seedAppConfig(app: appConfigFixture(appName: "Iron Works"));

      await tester.pumpNyWidgetSimple(RegisterPage());
      await settleFrames(tester);

      // The blurb is a RichText, so the finder has to look inside its spans.
      expect(find.textContaining("Iron Works", findRichText: true),
          findsOneWidget);
    });
  });

  nyGroup('ProfilePage', () {
    nyWidgetTest('lists every account action', (tester) async {
      await tester.pumpNyWidgetSimple(ProfilePage());
      await settleFrames(tester);

      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Account Details'), findsOneWidget);
      expect(find.text('Account Orders'), findsOneWidget);
      expect(find.text('Terms and conditions'), findsOneWidget);
      expect(find.text('Privacy policy'), findsOneWidget);
      expect(find.text('Logout'), findsOneWidget);
      expect(find.text('Delete Account'), findsOneWidget);
    });

    nyWidgetTest('is state managed so its confirm dialogs work',
        (tester) async {
      await tester.pumpNyWidgetSimple(ProfilePage());
      await settleFrames(tester);
      dynamic state = tester.state(find.byType(ProfilePage));

      // ProfileController's confirmAction / lockRelease / showToastSuccess all
      // reach the page over the event bus.
      expect(state.stateManaged, isTrue);
    });
  });

  nyGroup('NotFoundPage', () {
    nyWidgetTest('says the page was not found', (tester) async {
      await tester.pumpNyWidgetSimple(NotFoundPage());
      await settleFrames(tester);

      expect(find.text('Not Found'), findsOneWidget);
      expect(find.text('Page not found'), findsOneWidget);
    });
  });

  nyGroup('BookAClassPage', () {
    nyWidgetTest('shows a calendar and an empty timetable with no classes',
        (tester) async {
      useTallScreen(tester);
      await tester.pumpNyWidgetSimple(BookAClassPage());
      await settleFrames(tester);

      expect(find.text('BOOK A CLASS'), findsOneWidget);
      expect(find.byType(TableCalendar<Product>), findsOneWidget);
      expect(find.text('NO CLASSES FOUND'), findsOneWidget);
      expect(find.text('REFRESH'), findsOneWidget);
    });

    nyWidgetTest('lists the classes that run on the selected day',
        (tester) async {
      // The timetable matches a class to a day by weekday name, so the fixture
      // has to run today for it to show up under today's selection.
      DateTime today = DateTime.now();
      Product todaysClass = gymClassFixture(
          name: "Morning HIIT",
          classTime: "${formatToDateTime(today)} 07:30:00");

      useTallScreen(tester);
      await tester.pumpNyWidgetSimple(BookAClassPage());
      await settleFrames(tester);
      dynamic state = tester.state(find.byType(BookAClassPage));

      // Stand in for the WooSignal fetch, then ask the list to reload.
      state.allClasses = <Product>[todaysClass];
      CollectionView.stateActions(BookAClassPage.classListState).refreshData();
      await settleFrames(tester);

      expect(find.byType(UserClassList), findsOneWidget);
      expect(find.textContaining('Morning HIIT'), findsOneWidget);
      expect(find.text('NO CLASSES FOUND'), findsNothing);
    });

    nyWidgetTest('a class on another weekday is not listed today',
        (tester) async {
      DateTime otherDay = DateTime.now().add(const Duration(days: 3));
      Product otherClass = gymClassFixture(
          name: "Evening Yoga",
          classTime: "${formatToDateTime(otherDay)} 18:00:00");

      useTallScreen(tester);
      await tester.pumpNyWidgetSimple(BookAClassPage());
      await settleFrames(tester);
      dynamic state = tester.state(find.byType(BookAClassPage));

      state.allClasses = <Product>[otherClass];
      CollectionView.stateActions(BookAClassPage.classListState).refreshData();
      await settleFrames(tester);

      expect(find.text('NO CLASSES FOUND'), findsOneWidget);
    });
  });

  nyGroup('DashboardPage', () {
    nySkip('greets the member and counts their classes', () async {
      // Expected: "Welcome back", the member's first name (or "My Account"),
      // the upcoming/past counts, and the My Classes + About tabs.
    },
        "The page cannot be pumped without a WordPress store. `init` calls "
        "wpFetchUserDetails(), and wp_json_api parses the response body "
        "straight into WPUserInfoResponse - with no store behind it that is a "
        "TypeError, which is an Error rather than an Exception, so "
        "NyBaseState.awaitData does not catch it and the page never leaves its "
        "full page loader. Both of its tabs are covered directly instead: "
        "MyClasses and AboutTab in widgets_test.dart.");
  });

  nyGroup('CheckoutConfirmationPage', () {
    /// A cart with one class and a complete billing address.
    Future<void> seedBooking() async {
      await Cart.getInstance
          .addToCart(cartLineItem: cartLineItemFixture(subtotal: "12.50"));
      CheckoutSession session = CheckoutSession.getInstance;
      session.billingDetails = billingDetailsFixture();
      session.paymentType = paymentTypeFixture();
      session.eventDay = "2026-09-01";
    }

    nyWidgetTest('shows the order summary and a way to pay', (tester) async {
      await seedBooking();

      useTallScreen(tester);
      await tester.pumpNyWidgetSimple(CheckoutConfirmationPage());
      await settleFrames(tester);

      expect(find.text('Checkout'), findsOneWidget);
      expect(find.text('Subtotal'), findsOneWidget);
      expect(find.text('Total'), findsOneWidget);
      expect(find.text('CHECKOUT'), findsOneWidget);
    });

    nyWidgetTest('prices the booking in the store currency', (tester) async {
      await seedBooking();

      useTallScreen(tester);
      await tester.pumpNyWidgetSimple(CheckoutConfirmationPage());
      await settleFrames(tester);

      expect(find.text('\$12.50'), findsWidgets);
    });

    nyWidgetTest('hides the coupon picker when the store has coupons off',
        (tester) async {
      seedAppConfig(app: appConfigFixture(couponEnabled: false));
      await seedBooking();

      useTallScreen(tester);
      await tester.pumpNyWidgetSimple(CheckoutConfirmationPage());
      await settleFrames(tester);

      expect(find.text('Coupon'), findsNothing);
    });
  });

  nyGroup('CheckoutStatusPage', () {
    nyWidgetTest('confirms the booking and empties the cart', (tester) async {
      await Cart.getInstance.addToCart(cartLineItem: cartLineItemFixture());
      CheckoutSession.getInstance.billingDetails = billingDetailsFixture();

      // The page reads its order from the route data, so it has to be routed
      // to rather than constructed.
      await pumpAppAt(tester, LandingPage.path.$1);
      routeTo(CheckoutStatusPage.path, data: orderFixture(id: 4242));
      await settleFrames(tester);

      expect(find.byType(CheckoutStatusPage), findsOneWidget);
      expect(find.text('Thank You!'), findsOneWidget);
      expect(find.textContaining('4242'), findsWidgets);

      // A completed booking clears what it was built from.
      expect(await Cart.getInstance.getCart(), isEmpty);
      expect(CheckoutSession.getInstance.billingDetails, isNull);
    });
  });
}
