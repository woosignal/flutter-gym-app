import 'package:flutter/material.dart';
import '../../config/storage_keys.dart';
import '/bootstrap/app_helper.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:woosignal/models/response/woosignal_app.dart';
import '/app/models/user.dart';

import '/resources/pages/dashboard_page.dart';
import 'package:wp_json_api/models/responses/wp_user_register_response.dart';
import 'package:wp_json_api/wp_json_api.dart';
import '/bootstrap/helpers.dart';
import '/bootstrap/wp_json_api_errors.dart';
import 'controller.dart';

class RegisterController extends Controller {
  final WooSignalApp? wooSignalApp = AppHelper.instance.appConfig;

  final TextEditingController tfEmailAddressController =
          TextEditingController(),
      tfPasswordController = TextEditingController(),
      tfFirstNameController = TextEditingController(),
      tfLastNameController = TextEditingController();

  bool termsAndConditionsAccepted = false;

  @override
  construct(BuildContext context) async {
    super.construct(context);

    termsAndConditionsAccepted = false;
  }

  signUpTapped() async {
    if (context == null) return;

    String email = tfEmailAddressController.text,
        password = tfPasswordController.text,
        firstName = tfFirstNameController.text,
        lastName = tfLastNameController.text;

    if (email.isNotEmpty) {
      email = email.trim();
    }

    // Rules are `FormValidator`s with the value supplied through `data`, in the
    // same order as before so the customer sees the same first complaint. The
    // older list shape is not understood by NyState's validate handler, so
    // nothing was ever checked and every form reached WordPress.
    validate(
        rules: {
          "terms and conditions": FormValidator.booleanTrue(
              message:
                  trans("Please read and accept the terms and conditions")),
          "first name": FormValidator()
              .notEmpty(message: trans("Please enter your first name"))
              .minLength(3,
                  message:
                      trans("Your first name must be at least 3 characters")),
          "last name": FormValidator()
              .notEmpty(message: trans("Please enter your last name"))
              .minLength(3,
                  message:
                      trans("Your last name must be at least 3 characters")),
          "email": FormValidator.email(
              message: trans("Please enter a valid email address")),
          // The store's own minimum (WP JSON API 5: 8 characters)
          "password": FormValidator.minLength(wpMinPasswordLength,
              message:
                  "${trans("Your password must be at least")} $wpMinPasswordLength ${trans("characters")}"),
        },
        data: {
          "terms and conditions": termsAndConditionsAccepted,
          "first name": firstName,
          "last name": lastName,
          "email": email,
          "password": password,
        },
        onSuccess: () async {
          WPUserRegisterResponse? wpUserRegisterResponse;
          try {
            // wcRegister creates a WooCommerce customer. No username is
            // sent: the store generates one from the email.
            wpUserRegisterResponse = await WPJsonAPI.instance.api(
              (request) => request.wcRegister(
                email: email.toLowerCase(),
                password: password,
                firstName: firstName,
                lastName: lastName,
              ),
            );
          } on Exception catch (e) {
            await showWpJsonApiError(context, e);
            return;
          }

          // Registering answers HTTP 201, so check for the session token
          // rather than a 200 status. Errors throw above.
          String? token = wpUserRegisterResponse?.data?.token;
          int? userId = wpUserRegisterResponse?.data?.user?.id;
          if (token == null || userId == null) {
            await showWpJsonApiError(context, Exception("No token"));
            await clearLocalSession();
            return;
          }

          // WooSignal only shows a member their own orders once it has
          // their token.
          await syncWooSignalCustomer();

          User user = User.fromUserAuthResponse(
              token: token, userId: userId.toString());
          await Auth.authenticate(data: user);

          await NyStorage.save(StorageKeysConfig.userType, 'user');

          routeTo(DashboardPage.path,
              navigationType: NavigationType.pushAndForgetAll);
        },
        lockRelease: 'register_user');
  }

  viewTOSModal() async {
    if (context == null) return;
    await showDialog(
      context: context!,
      builder: (context) => AlertDialog(
        backgroundColor: ThemeColorResolver.get(context).general.background,
        title: Text(trans("Actions")),
        content: Text(trans("View Terms and Conditions or Privacy policy")),
        actions: <Widget>[
          MaterialButton(
            onPressed: () async {
              pop();
              showTermsAndConditions();
            },
            child: Text(trans("Terms and Conditions")),
          ),
          MaterialButton(
            onPressed: () {
              pop();
              showPrivacyPolicy();
            },
            child: Text(trans("Privacy Policy")),
          ),
          Divider(
            color: Colors.grey.shade50,
          ),
          TextButton(
            onPressed: () {
              pop();
            },
            child: Text('Cancel'.tr()),
          ),
        ],
      ),
    );
  }

  void showTermsAndConditions() {
    openBrowserTab(url: wooSignalApp!.appTermsLink!);
  }

  void showPrivacyPolicy() {
    openBrowserTab(url: wooSignalApp!.appPrivacyLink!);
  }
}
