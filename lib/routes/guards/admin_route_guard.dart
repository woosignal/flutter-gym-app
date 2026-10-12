import '/config/storage_keys.dart';
import '/resources/pages/landing_page.dart';
import 'package:nylo_framework/nylo_framework.dart';

/* Admin Route Guard
|--------------------------------------------------------------------------
| Gate for the gym-owner screens. The user type is written at login from the
| WooGym plugin (`woogym/v1/me`, see LoginController). It only picks the
| screens: the plugin checks the member is an app admin on every admin request.
|
| Learn more https://nylo.dev/docs/7.x/router#route-guards
|-------------------------------------------------------------------------- */

class AdminRouteGuard extends NyRouteGuard {
  AdminRouteGuard();

  /// Role a signed-in gym owner is stored with.
  static const String adminUserType = "admin";

  /// Role every other signed-in member is stored with.
  static const String memberUserType = "user";

  /// Synchronous role check for the router's `authenticatedRoute(when:)`, which
  /// picks the screen a returning user boots into. Reads Backpack rather than
  /// storage because it runs while the router is being built - `userType` is in
  /// `StorageKeysConfig.syncedOnBoot()`, so it is already in memory by then.
  static bool isAdmin() =>
      Backpack.instance.read(StorageKeysConfig.userType) == adminUserType;

  /// Same, for a regular member.
  static bool isMember() =>
      Backpack.instance.read(StorageKeysConfig.userType) == memberUserType;

  @override
  Future<GuardResult> onBefore(RouteContext<dynamic> context) async {
    if (!await Auth.isAuthenticated()) {
      return redirect(LandingPage.path);
    }

    // Read from storage, not Backpack: `NyStorage.save` does not write through
    // to Backpack, so straight after login Backpack still holds the old value.
    String? userType = await StorageKeysConfig.userType.read();
    if (userType != adminUserType) {
      return redirect(LandingPage.path);
    }

    return next();
  }
}
