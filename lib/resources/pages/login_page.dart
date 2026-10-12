//  WooGym
//
//  Created by Anthony Gordon.
//  2025, WooSignal Ltd. All rights reserved.
//

//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.

import 'package:flutter/material.dart';
import '/app/controllers/login_controller.dart';
import '/bootstrap/app_helper.dart';
import '/bootstrap/helpers.dart';
import '/resources/themes/color_styles.dart';
import '/resources/widgets/buttons/buttons.dart';
import '/resources/widgets/safearea_widget.dart';
import '/resources/widgets/woosignal_ui.dart';
import 'package:nylo_framework/nylo_framework.dart';

class LoginPage extends NyStatefulWidget<LoginController> {
  static RouteView path = ("/login", (_) => LoginPage());

  LoginPage() : super(child: () => _LoginPageState());
}

class _LoginPageState extends NyPage<LoginPage> {

  /// Required: `LoginController.validate(..., lockRelease: "login")` reaches this
  /// page through the event bus, so the page must be state managed for the
  /// login button to do anything.
  @override
  bool get stateManaged => true;

  @override
  Widget view(BuildContext context) {
    ColorStyles color = ThemeColorResolver.get(context);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        automaticallyImplyLeading: true,
      ),
      body: SafeAreaWidget(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              StoreLogo(),
              Column(
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Email'.tr(),
                  ),
                  InputField(
                    cursorColor: color.general.primaryAccent,
                    controller: widget.controller.tfEmailController,
                    decoration: InputDecoration(
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: color.general.primaryAccent),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: color.general.primaryAccent),
                      ),
                    ),
                    formValidator: FormValidator.email(),
                  ),
                  const SizedBox(
                    height: 16,
                  ),
                  Text(
                    'Password'.tr(),
                  ),
                  const SizedBox(
                    height: 8,
                  ),
                  InputField(
                    cursorColor: color.general.primaryAccent,
                    controller: widget.controller.tfPasswordController,
                    decoration: InputDecoration(
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: color.general.primaryAccent),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: color.general.primaryAccent),
                      ),
                    ),
                    obscureText: true,
                    // canSeePassword: true
                  ),
                  const SizedBox(
                    height: 16,
                  ),
                  Button.secondary(
                    onPressed: widget.controller.loginUser,
                    text: 'Login'.tr(),
                    isLoading: isLocked('login'),
                  ),
                  TextButton(
                    onPressed: () {
                      String? forgotPasswordUrl = AppHelper
                          .instance.appConfig!.wpLoginForgotPasswordUrl;
                      if (forgotPasswordUrl != null) {
                        openBrowserTab(url: forgotPasswordUrl);
                      } else {
                        NyLogger.info(
                            "No URL found for \"forgot password\".\nAdd your forgot password URL here https://woosignal.com/dashboard/apps");
                      }
                    },
                    child: Text(
                      'Forgotten your password?'.tr(),
                    ),
                  )
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}
