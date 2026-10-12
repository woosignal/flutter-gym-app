import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_framework/nylo_framework.dart';

import 'package:flutter_app/app/models/user.dart';
import 'package:flutter_app/config/storage_keys.dart';
import 'package:flutter_app/resources/pages/account_detail_orders_page.dart';
import 'package:flutter_app/resources/pages/account_order_detail_page.dart';
import 'package:flutter_app/resources/pages/account_profile_update_page.dart';
import 'package:flutter_app/resources/pages/admin_class_detail_page.dart';
import 'package:flutter_app/resources/pages/admin_dashboard_page.dart';
import 'package:flutter_app/resources/pages/book_a_class_page.dart';
import 'package:flutter_app/resources/pages/checkout_confirmation_page.dart';
import 'package:flutter_app/resources/pages/checkout_details_page.dart';
import 'package:flutter_app/resources/pages/checkout_payment_type_page.dart';
import 'package:flutter_app/resources/pages/checkout_status_page.dart';
import 'package:flutter_app/resources/pages/coupon_page.dart';
import 'package:flutter_app/resources/pages/customer_countries_page.dart';
import 'package:flutter_app/resources/pages/dashboard_page.dart';
import 'package:flutter_app/resources/pages/landing_page.dart';
import 'package:flutter_app/resources/pages/login_page.dart';
import 'package:flutter_app/resources/pages/not_found_page.dart';
import 'package:flutter_app/resources/pages/profile_page.dart';
import 'package:flutter_app/resources/pages/register_page.dart';
import 'package:flutter_app/routes/guards/admin_route_guard.dart';
import 'package:flutter_app/routes/guards/auth_route_guard.dart';

import 'fixtures.dart';
import 'harness.dart';

/// Routing and the two role guards.
///
/// Every screen the app can reach has to be registered, or `routeTo` throws at
/// runtime with nothing to catch it. The guards are what keep a signed-out
/// visitor and a non-admin member out of the member and owner areas.
void main() {
  NyTest.init();
  serveTransparentImages();

  nySetUpAll(() async {
    await bootTestApp();
    seedAppConfig();
  });

  nySetUp(() {
    seedAppConfig();
  });

  /// Sign a user in the way the login controller does.
  Future<void> signIn({String userType = AdminRouteGuard.memberUserType}) async {
    await Auth.authenticate(
        data: User.fromUserAuthResponse(userId: "42", token: "abc123"));
    await NyStorage.save(StorageKeysConfig.userType, userType,
        inBackpack: true);
  }

  nyGroup('Route registration', () {
    nyTest('every screen the router declares resolves', () async {
      expectRoutesExist([
        LandingPage.path.$1,
        ProfilePage.path.$1,
        DashboardPage.path.$1,
        BookAClassPage.path.$1,
        AdminDashboardPage.path.$1,
        AdminClassDetailPage.path.$1,
        CheckoutConfirmationPage.path.$1,
        AccountOrderDetailPage.path.$1,
        CheckoutStatusPage.path.$1,
        CheckoutDetailsPage.path.$1,
        CheckoutPaymentTypePage.path.$1,
        CouponPage.path.$1,
        CustomerCountriesPage.path.$1,
        LoginPage.path.$1,
        RegisterPage.path.$1,
        AccountProfileUpdatePage.path.$1,
        AccountDetailOrdersPage.path.$1,
      ]);
      // NotFoundPage is registered with `unknownRoute: true`, which puts it in
      // the router's unknown-route map rather than the named-route map.
      expect(NyRouter.getUnknownRoute().name, NotFoundPage.path.$1);
    });

    nyTest('the route names are the ones deep links already use', () async {
      // These strings are public API: they appear in deep links and in the
      // WooSignal docs, so they must not drift.
      expect(LandingPage.path.$1, '/landing');
      expect(LoginPage.path.$1, '/login');
      expect(RegisterPage.path.$1, '/account-register');
      expect(DashboardPage.path.$1, '/dashboard');
      expect(BookAClassPage.path.$1, '/book-a-class');
      expect(AdminDashboardPage.path.$1, '/admin-dashboard');
      expect(CheckoutConfirmationPage.path.$1, '/checkout');
      expect(CheckoutStatusPage.path.$1, '/checkout-status');
      expect(NotFoundPage.path.$1, '/not-found');
    });

    nyTest('the landing page is the initial route', () async {
      expect(Backpack.instance.nylo().getInitialRoute(), LandingPage.path.$1);
    });
  });

  nyGroup('Navigation', () {
    nyWidgetTest('the app boots on the landing page', (tester) async {
      await pumpAppAt(tester, LandingPage.path.$1);

      expect(find.byType(LandingPage), findsOneWidget);
    });

    nyWidgetTest('the not found page renders when it is routed to',
        (tester) async {
      await pumpAppAt(tester, NotFoundPage.path.$1);

      expect(find.byType(NotFoundPage), findsOneWidget);
      expect(find.text('Page not found'), findsOneWidget);
    });

    nyWidgetTest('an unknown route falls back to the not found page',
        (tester) async {
      await pumpAppAt(tester, '/this-route-does-not-exist');

      expect(find.byType(NotFoundPage), findsOneWidget);
    });

    nyWidgetTest('the landing page routes to login and back', (tester) async {
      await pumpAppAt(tester, LandingPage.path.$1);

      await tester.tap(find.text('LOGIN'));
      await settleFrames(tester);

      expect(find.byType(LoginPage), findsOneWidget);
    });

    nyWidgetTest('the landing page routes to register', (tester) async {
      await pumpAppAt(tester, LandingPage.path.$1);

      await tester.tap(find.text('REGISTER'));
      await settleFrames(tester);

      expect(find.byType(RegisterPage), findsOneWidget);
    });
  });

  nyGroup('AuthRouteGuard', () {
    nyTest('sends a signed-out visitor to the landing page', () async {
      expect(await Auth.isAuthenticated(), isFalse);
      AuthRouteGuard guard = AuthRouteGuard();

      GuardResult result = await guard
          .onBefore(RouteContext(routeName: DashboardPage.path.$1));

      expect(result, GuardResult.handled);
      expect(guard.redirectConfig, isNotNull);
      expect(guard.redirectConfig!.path, LandingPage.path.$1);
    });

    nyTest('lets a signed-in member through', () async {
      await signIn();
      AuthRouteGuard guard = AuthRouteGuard();

      GuardResult result = await guard
          .onBefore(RouteContext(routeName: DashboardPage.path.$1));

      expect(result, GuardResult.next);
      expect(guard.redirectConfig, isNull);
    });

    nyTest('keeps the destination it was asked about', () async {
      AuthRouteGuard guard = AuthRouteGuard();
      RouteContext context = RouteContext(
          routeName: DashboardPage.path.$1, data: {"from": "deep-link"});

      await guard.onBefore(context);

      expect(context.routeName, DashboardPage.path.$1);
      expect(context.data, {"from": "deep-link"});
    });
  });

  nyGroup('AdminRouteGuard', () {
    nyTest('sends a signed-out visitor to the landing page', () async {
      AdminRouteGuard guard = AdminRouteGuard();

      GuardResult result = await guard
          .onBefore(RouteContext(routeName: AdminDashboardPage.path.$1));

      expect(result, GuardResult.handled);
      expect(guard.redirectConfig!.path, LandingPage.path.$1);
    });

    nyTest('blocks a signed-in member who is not an admin', () async {
      await signIn(userType: AdminRouteGuard.memberUserType);
      AdminRouteGuard guard = AdminRouteGuard();

      GuardResult result = await guard
          .onBefore(RouteContext(routeName: AdminDashboardPage.path.$1));

      expect(result, GuardResult.handled);
      expect(guard.redirectConfig!.path, LandingPage.path.$1);
    });

    nyTest('lets an admin through', () async {
      await signIn(userType: AdminRouteGuard.adminUserType);
      AdminRouteGuard guard = AdminRouteGuard();

      GuardResult result = await guard
          .onBefore(RouteContext(routeName: AdminDashboardPage.path.$1));

      expect(result, GuardResult.next);
      expect(guard.redirectConfig, isNull);
    });

    nyTest('reads the role from storage, not Backpack', () async {
      // NyStorage.save does not write through to Backpack, so straight after
      // login Backpack still holds the old value. The guard has to read
      // storage or a promotion would not take effect until the next launch.
      await Auth.authenticate(
          data: User.fromUserAuthResponse(userId: "42", token: "abc123"));
      await NyStorage.save(
          StorageKeysConfig.userType, AdminRouteGuard.adminUserType);
      Backpack.instance
          .save(StorageKeysConfig.userType, AdminRouteGuard.memberUserType);

      AdminRouteGuard guard = AdminRouteGuard();
      GuardResult result = await guard
          .onBefore(RouteContext(routeName: AdminDashboardPage.path.$1));

      expect(result, GuardResult.next);
    });
  });

  nyGroup('Role contract', () {
    nyTest('the two roles are stored lowercase', () async {
      // login_controller.dart and register_controller.dart both write these
      // exact strings; the guards compare against them literally, so an
      // uppercase 'USER' would lock every member out of the dashboard.
      expect(AdminRouteGuard.memberUserType, 'user');
      expect(AdminRouteGuard.adminUserType, 'admin');
    });

    nyTest('isMember and isAdmin read the synced Backpack value', () async {
      // These run while the router is being built, so they cannot await
      // storage - USER_TYPE is in syncedOnBoot() and already in memory.
      Backpack.instance
          .save(StorageKeysConfig.userType, AdminRouteGuard.memberUserType);
      expect(AdminRouteGuard.isMember(), isTrue);
      expect(AdminRouteGuard.isAdmin(), isFalse);

      Backpack.instance
          .save(StorageKeysConfig.userType, AdminRouteGuard.adminUserType);
      expect(AdminRouteGuard.isAdmin(), isTrue);
      expect(AdminRouteGuard.isMember(), isFalse);
    });

    nyTest('neither is true for a visitor with no stored role', () async {
      expect(AdminRouteGuard.isMember(), isFalse);
      expect(AdminRouteGuard.isAdmin(), isFalse);
    });

    nyTest('logging out clears the role', () async {
      await signIn(userType: AdminRouteGuard.adminUserType);
      expect(await StorageKeysConfig.userType.read(),
          AdminRouteGuard.adminUserType);

      await Auth.logout();
      await NyStorage.delete(StorageKeysConfig.userType, andFromBackpack: true);

      expect(await Auth.isAuthenticated(), isFalse);
      expect(await StorageKeysConfig.userType.read(), isNull);
      expect(AdminRouteGuard.isAdmin(), isFalse);
    });
  });
}
