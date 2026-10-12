import '/resources/pages/not_found_page.dart';
import '/resources/pages/account_detail_orders_page.dart';
import '/resources/pages/admin_class_detail_page.dart';
import '/resources/pages/admin_dashboard_page.dart';
import '/resources/pages/book_a_class_page.dart';
import '/resources/pages/dashboard_page.dart';
import '/resources/pages/profile_page.dart';
import '/resources/pages/landing_page.dart';
import '/resources/pages/login_page.dart';
import '/resources/pages/account_order_detail_page.dart';
import '/resources/pages/account_profile_update_page.dart';
import '/resources/pages/register_page.dart';
import '/resources/pages/checkout_confirmation_page.dart';
import '/resources/pages/checkout_details_page.dart';
import '/resources/pages/checkout_payment_type_page.dart';
import '/resources/pages/checkout_status_page.dart';
import '/resources/pages/coupon_page.dart';
import '/resources/pages/customer_countries_page.dart';
import '/routes/guards/admin_route_guard.dart';
import '/routes/guards/auth_route_guard.dart';
import 'package:nylo_framework/nylo_framework.dart';

/* App Router
|--------------------------------------------------------------------------
| * [Tip] Create pages faster 🚀
| Run the below in the terminal to create new a page.
| "dart run nylo_framework:main make:page profile_page"
|
| * [Tip] Add a route guard 🔑
| Run the below in the terminal to create a new route guard.
| "dart run nylo_framework:main make:route_guard check_subscription"
|
| Learn more https://nylo.dev/docs/7.x/router
|-------------------------------------------------------------------------- */

appRouter() => nyRoutes((router) {
  // User section
  router.add(LandingPage.path).initialRoute();

  router.add(ProfilePage.path);

  // routeGuards keep a signed-out user out of the member area;
  // authenticatedRoute(when:) picks the screen a returning member boots into.
  router
      .add(DashboardPage.path, routeGuards: [AuthRouteGuard()])
      .authenticatedRoute(when: AdminRouteGuard.isMember);

  router.add(BookAClassPage.path);

  router
      .add(AdminDashboardPage.path, routeGuards: [AdminRouteGuard()])
      .authenticatedRoute(when: AdminRouteGuard.isAdmin);

  router.add(AdminClassDetailPage.path);

  // Checkout Section
  router.add(CheckoutConfirmationPage.path);

  router.add(
      AccountOrderDetailPage.path);

  router.add(CheckoutStatusPage.path);

  router.add(CheckoutDetailsPage.path,
      transitionType: TransitionType.bottomToTop());

  router.add(
      CheckoutPaymentTypePage.path,
      transitionType: TransitionType.bottomToTop());

  router.add(CouponPage.path,
      transitionType: TransitionType.bottomToTop());

  router.add(
      CustomerCountriesPage.path,
      transitionType: TransitionType.bottomToTop());

  // Account Section

  router.add(LoginPage.path);

  router.add(
      RegisterPage.path);

  router.add(
      AccountProfileUpdatePage.path);

  router.add(
      AccountDetailOrdersPage.path);

      // `unknownRoute: true`, not the fluent `.unknownRoute()`: only the
      // parameter form registers the route as the fallback. The fluent form
      // stores it as an ordinary route and then flips a flag, leaving the
      // router with no fallback at all, so an unrecognised route name throws
      // instead of landing here.
      router.add(NotFoundPage.path, unknownRoute: true);
    });
