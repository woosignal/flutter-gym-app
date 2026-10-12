//  WooGym
//
//  Created by Anthony Gordon.
//  2025, WooSignal Ltd. All rights reserved.
//

//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '/resources/pages/login_page.dart';
import '/resources/pages/register_page.dart';
import '/resources/widgets/buttons/buttons.dart';
import '/resources/widgets/safearea_widget.dart';
import '/resources/widgets/video_background_player_widget.dart';
import '/resources/widgets/woosignal_ui.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:woosignal/models/response/woosignal_app.dart';
import '/bootstrap/app_helper.dart';

class LandingPage extends NyStatefulWidget {
  static RouteView path = ("/landing", (_) => LandingPage());

  LandingPage() : super(child: () => _LandingPageState());
}

class _LandingPageState extends NyPage<LandingPage> {
  /// Read lazily and nullable: `appConfig` is null when the WooSignal boot call
  /// failed, and a field initialiser would take the whole page down with it.
  WooSignalApp? get wooSignalApp => AppHelper.instance.appConfig;

  @override
  Widget view(BuildContext context) {
    return Scaffold(
      body: Container(
        child: Stack(
          children: [
            VideoBackgroundPlayerWidget(
              color: Colors.tealAccent,
              opacity: 0.7,
            ).faderBottom(strength: 1.0, color: Colors.teal),
            SafeAreaWidget(
              child: Container(
                color: Colors.transparent,
                padding: EdgeInsets.only(bottom: 20),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      StoreLogo(
                        color: Colors.white,
                      ).paddingOnly(bottom: 20),
                      Text(
                              "Welcome to {{name}}".tr(arguments: {
                                "name": wooSignalApp?.appName ?? "WooGym"
                              }),
                              style: textTheme.headlineLarge!
                                  .copyWith(color: Colors.white))
                          .fontWeightBold()
                          .paddingOnly(bottom: 20),
                      Text("Let's get started!".tr(),
                              style: textTheme.headlineSmall!
                                  .copyWith(color: Colors.white))
                          .paddingOnly(bottom: 40),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Button.primary(
                              onPressed: () => routeTo(LoginPage.path),
                              text: 'Login'.tr().toUpperCase(),
                            ),
                          ),
                          Flexible(
                            child: Button.primary(
                              onPressed: () => routeTo(RegisterPage.path),
                              text: 'Register'.tr().toUpperCase(),
                            ),
                          ),
                        ],
                      ).withGap(20)
                    ],
                  ),
                ),
              ),
            ).animate().fadeIn(duration: Duration(seconds: 1)),
          ],
        ),
      ),
    );
  }
}
