import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:wp_json_api/models/responses/wp_user_login_response.dart';
import 'package:wp_json_api/wp_json_api.dart' as wp;

import '/app/networking/woogym_api_service.dart';
import '/bootstrap/helpers.dart';
import '/bootstrap/wp_json_api_errors.dart';
import '/config/storage_keys.dart';
import '/resources/pages/admin_dashboard_page.dart';
import '/resources/pages/dashboard_page.dart';
import '/app/models/user.dart';
import 'controller.dart';

class LoginController extends Controller {
  final TextEditingController tfEmailController = TextEditingController(),
      tfPasswordController = TextEditingController();

  loginUser() async {
    String email = tfEmailController.text, password = tfPasswordController.text;

    // Rules are `FormValidator`s with the value supplied through `data`.
    // The older `{"email": [email, "email"]}` shape is not understood by
    // NyState's validate handler, so nothing was ever checked and every form
    // reached WordPress.
    validate(
        rules: {
          "email": FormValidator.email(
              message: trans("Please enter a valid email address")),
          "password": FormValidator.notEmpty(
              message: trans("Please enter your password")),
        },
        data: {
          "email": email,
          "password": password,
        },
        onSuccess: () async {
          WPUserLoginResponse? wpUserLoginResponse;
          try {
            // `login` takes the username or the email address.
            wpUserLoginResponse = await wp.WPJsonAPI.instance.api(
                (request) => request.wpLogin(login: email, password: password));
          } on Exception catch (e) {
            await showWpJsonApiError(context, e,
                fallback: "Invalid login credentials");
            return;
          }

          // Errors throw above; a successful login always carries a token.
          String? token = wpUserLoginResponse?.data?.token;
          int? userId = wpUserLoginResponse?.data?.user?.id;
          if (token == null || userId == null) {
            await showWpJsonApiError(context, Exception("No token"));
            await clearLocalSession();
            return;
          }

          // WooSignal only shows a member their own orders once it has
          // their token.
          await syncWooSignalCustomer();

          // Admins are members with the "App admin" option on the store,
          // which the WooGym plugin checks on every admin request too.
          bool isAdmin = false;
          try {
            isAdmin = await WooGymApiService().isAppAdmin() ?? false;
          } on Exception catch (e) {
            NyLogger.error(e.toString());
          }

          User user = User.fromUserAuthResponse(
              token: token, userId: userId.toString());
          await Auth.authenticate(data: user);

          if (isAdmin) {
            await NyStorage.save(StorageKeysConfig.userType, 'admin');
            routeTo(AdminDashboardPage.path,
                navigationType: NavigationType.pushAndForgetAll);
          } else {
            await NyStorage.save(StorageKeysConfig.userType, 'user');
            routeTo(DashboardPage.path,
                navigationType: NavigationType.pushAndForgetAll);
          }
        },
        lockRelease: "login");
  }
}
