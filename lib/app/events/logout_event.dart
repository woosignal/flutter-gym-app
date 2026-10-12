import 'package:nylo_framework/nylo_framework.dart';
import 'package:wp_json_api/wp_json_api.dart';

import '/app/models/cart.dart';
import '/bootstrap/app_helper.dart';
import '/bootstrap/helpers.dart';
import '/bootstrap/wp_json_api_errors.dart';

/// Logs the member out.
///
/// Fire it with `data: {"session_expired": true}` when the store rejected the
/// member's token (wp_json_api's `InvalidUserTokenException`); the token is
/// then only cleared on this device.
class LogoutEvent implements NyEvent {
  @override
  final listeners = {DefaultListener: DefaultListener()};
}

class DefaultListener extends NyListener {
  @override
  handle(dynamic event) async {
    bool sessionExpired = event is Map && event['session_expired'] == true;
    if (!sessionExpired) {
      await _revokeToken();
    }

    await clearLocalSession();
    clearWooSignalCustomer();
    await Cart.getInstance.clear();
    routeToInitial(transitionType: TransitionType.bottomToTop());
  }

  /// Revokes the token on the store (WP JSON API 5.0+). Logging out on this
  /// device never waits on, or fails because of, the store.
  Future<void> _revokeToken() async {
    try {
      if (AppHelper.instance.appConfig?.wpLoginEnabled == 1 &&
          await WPJsonAPI.wpUserLoggedIn()) {
        await WPJsonAPI.instance
            .api((request) => request.wpLogout())
            .timeout(const Duration(seconds: 10));
      }
    } catch (e) {
      NyLogger.error(e.toString());
    }
  }
}
