import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
import '/bootstrap/app_helper.dart';
import 'controller.dart';

class DashboardController extends Controller {
  final AppHelper _appHelper = AppHelper.instance;

  /// Show the location on Google Maps
  showLocationOnGoogleMaps() async {
    await openUrl(getEnv('GYM_LOCATION'),
        mode: UrlLaunchModeType.platformDefault);
  }

  /// Show the website
  showWebsite() async {
    if (_appHelper.appConfig?.wpLoginBaseUrl == null) {
      NyLogger.debug("Your app base url is not set");
      return;
    }
    await openUrl(_appHelper.appConfig!.wpLoginBaseUrl!,
        mode: UrlLaunchModeType.platformDefault);
  }

  /// Show the contact us modal
  showContactUsModal() {
    showModalBottomSheet(
        context: context!,
        builder: (BuildContext context) {
          return SafeArea(
            child: Container(
              height: 150,
              padding: EdgeInsets.only(top: 16),
              child: ListView(
                  padding: EdgeInsets.zero,
                  physics: NeverScrollableScrollPhysics(),
                  children: ListTile.divideTiles(
                      context: context,
                      color: Colors.grey.shade300,
                      tiles: [
                        if (getEnv('GYM_PHONE_NUMBER') != null)
                          ListTile(
                            leading: Icon(Icons.phone),
                            title: Text("Call us".tr()),
                            onTap: () async => await _launchPhoneCall(
                                getEnv('GYM_PHONE_NUMBER')),
                          ),
                        if (getEnv('GYM_EMAIL_ADDRESS') != null)
                          ListTile(
                            leading: Icon(Icons.email),
                            title: Text("Email us".tr()),
                            onTap: () async =>
                                await _launchEmail(getEnv('GYM_EMAIL_ADDRESS')),
                          ),
                      ]).toList()),
            ),
          );
        });
  }

  _launchPhoneCall(String phoneNumber) async {
    await openUrl(Uri(scheme: 'tel', path: phoneNumber).toString(),
        mode: UrlLaunchModeType.platformDefault);
  }

  _launchEmail(String email) async {
    await openUrl(Uri(scheme: 'mailto', path: email).toString(),
        mode: UrlLaunchModeType.platformDefault);
  }
}
