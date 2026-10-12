//  WooGym
//
//  Created by Anthony Gordon.
//  2026, WooSignal Ltd. All rights reserved.
//

//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.

import 'package:nylo_framework/nylo_framework.dart';
import 'package:wp_json_api/exceptions/invalid_user_token_exception.dart';
import 'package:wp_json_api/wp_json_api.dart';
import '/app/models/class_booking.dart';
import '/bootstrap/app_helper.dart';

/* WooGym API
|--------------------------------------------------------------------------
| The WooGym WordPress plugin's REST API (`woogym/v1`, plugin 1.1.0+) on the
| store. WooSignal only shows a customer their own orders, so bookings for
| everyone on a class are counted by the store instead.
|
| Admin requests send the customer's WP JSON API token; the plugin checks
| their "App admin" option itself.
|-------------------------------------------------------------------------- */

class WooGymApiService extends NyApiService {
  WooGymApiService()
      : super(
          // The logger prints request headers, which carry the customer's
          // token on admin requests.
          useNetworkLogger: getEnv('APP_DEBUG', defaultValue: false) == true,
        );

  @override
  String get baseUrl => wooGymApiBaseUrl(
      AppHelper.instance.appConfig?.wpLoginBaseUrl,
      AppHelper.instance.appConfig?.wpLoginWpApiPath);

  /// Places booked on [productId] on [date] (YYYY-MM-DD), or null if the
  /// store couldn't be reached or doesn't have WooGym 1.1.0+.
  Future<ClassBookings?> classBookings(
      {required int productId, required String date}) async {
    Map<String, dynamic>? json = await _get(
        "/woogym/v1/classes/$productId/bookings",
        queryParameters: {"date": date});
    return json == null ? null : ClassBookings.fromJson(json);
  }

  /// The customers booked on [productId] on [date] (YYYY-MM-DD), for app
  /// admins. Null if the store refused or couldn't be reached.
  ///
  /// Throws [InvalidUserTokenException] when the customer's session has
  /// expired.
  Future<List<ClassParticipant>?> classParticipants(
      {required int productId, required String date}) async {
    Map<String, dynamic>? json = await _get(
        "/woogym/v1/classes/$productId/participants",
        queryParameters: {"date": date},
        authenticated: true);
    if (json == null || json['participants'] is! List) return null;
    return (json['participants'] as List)
        .whereType<Map>()
        .map((p) => ClassParticipant.fromJson(Map<String, dynamic>.from(p)))
        .toList();
  }

  /// Whether the logged in customer is an app admin. Null if the store
  /// couldn't be reached or doesn't have WooGym 1.1.0+.
  ///
  /// Throws [InvalidUserTokenException] when the customer's session has
  /// expired.
  Future<bool?> isAppAdmin() async {
    Map<String, dynamic>? json =
        await _get("/woogym/v1/me", authenticated: true);
    if (json == null) return null;
    return json['is_app_admin'] == true;
  }

  Future<Map<String, dynamic>?> _get(String path,
      {Map<String, dynamic>? queryParameters,
      bool authenticated = false}) async {
    String? token;
    if (authenticated) {
      token = await WPJsonAPI.wpUserToken();
      if (token == null || token.isEmpty) {
        throw InvalidUserTokenException();
      }
    }

    NyResponse<dynamic> response;
    try {
      response = await networkResponse<dynamic>(
        request: (request) =>
            request.get(path, queryParameters: queryParameters),
        bearerToken: token,
        shouldRetry: false,
      );
    } on Exception catch (e) {
      NyLogger.error(e.toString());
      return null;
    }

    if (authenticated && response.statusCode == 401) {
      throw InvalidUserTokenException();
    }
    dynamic data = response.rawData;
    if (!response.isSuccessful || data is! Map) {
      NyLogger.error(
          "WooGym API $path failed (${response.statusCode}). Is the WooGym plugin 1.1.0+ installed on your store?");
      return null;
    }
    return Map<String, dynamic>.from(data);
  }
}

/// Joins the store's base URL and WP JSON path (e.g. `https://gym.com` and
/// `wp-json`) the same way however the slashes were entered on WooSignal.
String wooGymApiBaseUrl(String? baseUrl, String? wpJsonPath) {
  String base = (baseUrl ?? "").trim().replaceAll(RegExp(r'/+$'), "");
  String path = (wpJsonPath ?? "").trim().replaceAll(RegExp(r'^/+|/+$'), "");
  if (path.isEmpty) path = "wp-json";
  return "$base/$path";
}
