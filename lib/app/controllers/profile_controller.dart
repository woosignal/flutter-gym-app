import 'package:flutter/material.dart';
import '/app/events/logout_event.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:woosignal/models/response/woosignal_app.dart';
import 'package:wp_json_api/models/responses/wp_user_delete_response.dart';
import 'package:wp_json_api/wp_json_api.dart';

import '/bootstrap/app_helper.dart';
import '/bootstrap/helpers.dart';
import '/bootstrap/wp_json_api_errors.dart';

import 'controller.dart';

class ProfileController extends Controller {
  final WooSignalApp? wooSignalApp = AppHelper.instance.appConfig;

  Future<void> _wpDeleteAccount(String password) async {
    lockRelease('delete_account', perform: () async {
      WPUserDeleteResponse? wpUserDeleteResponse;
      try {
        wpUserDeleteResponse = await WPJsonAPI.instance
            .api((request) => request.wpUserDelete(password: password));
      } on Exception catch (e) {
        await showWpJsonApiError(context, e);
        return;
      }

      if (wpUserDeleteResponse != null) {
        showToastSuccess(description: trans("Account deleted"));
        // wpUserDelete has already cleared the session on this device.
        await event<LogoutEvent>(data: {"session_expired": true});
      }
    });
  }

  /// The store asks for the member's password before it deletes their
  /// account (WP JSON API 5.0+).
  deleteAccount() async {
    if (context == null) return;
    TextEditingController tfPassword = TextEditingController();
    String? password = await showDialog<String>(
      context: context!,
      builder: (context) => AlertDialog(
        title: Text("Delete Account".tr()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Enter your password to confirm".tr()),
            TextField(
              controller: tfPassword,
              obscureText: true,
              autofocus: true,
              keyboardType: TextInputType.visiblePassword,
              decoration: InputDecoration(labelText: "Password".tr()),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text("Cancel".tr()),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(tfPassword.text),
            child: Text("Delete Account".tr()),
          ),
        ],
      ),
    );

    if (password == null) return;
    if (password.isEmpty) {
      showToastOops(description: "Enter your password to confirm".tr());
      return;
    }
    await _wpDeleteAccount(password);
  }

  logout() {
    confirmAction(() async => await event<LogoutEvent>(), title: "Logout".tr());
  }

  void showTermsAndConditions() {
    openBrowserTab(url: wooSignalApp!.appTermsLink!);
  }

  void showPrivacyPolicy() {
    openBrowserTab(url: wooSignalApp!.appPrivacyLink!);
  }
}
