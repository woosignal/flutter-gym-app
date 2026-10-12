//  WooGym
//
//  Created by Anthony Gordon.
//  2025, WooSignal Ltd. All rights reserved.
//

//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.

import 'package:flutter/material.dart';
import '/resources/widgets/app_loader_widget.dart';

import '/resources/widgets/buttons/buttons.dart';
import '/resources/widgets/woosignal_ui.dart';
import 'package:nylo_framework/nylo_framework.dart';
import '/bootstrap/wp_json_api_errors.dart';
import 'package:wp_json_api/models/responses/wp_user_info_response.dart';
import 'package:wp_json_api/models/responses/wp_user_info_updated_response.dart';
import 'package:wp_json_api/wp_json_api.dart';

class AccountProfileUpdatePage extends NyStatefulWidget {
  static RouteView path = ("/account-update", (_) => AccountProfileUpdatePage());

  AccountProfileUpdatePage() : super(child: () => _AccountProfileUpdatePageState());
}

class _AccountProfileUpdatePageState extends NyPage<AccountProfileUpdatePage> {
  /// Shown full-page while `get init` runs, and whenever `setLoading()` is set
  /// on this page. Uses the app's own spinner so every loading surface matches.
  @override
  LoadingStyle get loadingStyle =>
      LoadingStyle.normal(child: Scaffold(body: Center(child: AppLoaderWidget())));


  final TextEditingController _tfFirstName = TextEditingController(),
      _tfLastName = TextEditingController();

  @override
  get init => () async {
    await _fetchUserDetails();
  };

  _fetchUserDetails() async {
    WPUserInfoResponse? wpUserInfoResponse;
    try {
      wpUserInfoResponse =
          await WPJsonAPI.instance.api((request) => request.wpGetUserInfo());
    } on Exception catch (e) {
      // An expired session logs the member out.
      await showWpJsonApiError(context, e);
      return;
    }

    _tfFirstName.text = wpUserInfoResponse?.data?.firstName ?? "";
    _tfLastName.text = wpUserInfoResponse?.data?.lastName ?? "";
  }

  @override
  Widget view(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          title: Text(
            trans("Update Details"),
            style: TextStyle(
              fontSize: 20,
            ),
          ),
          centerTitle: true,
          elevation: 1,
        ),
        body: afterLoad(
            child: () => SafeArea(
                  child: Column(
                    children: [
                      Expanded(
                        child: Container(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              Flexible(
                                child: Row(
                                  children: [
                                    Flexible(
                                      child: TextEditingRow(
                                        heading: trans("First Name"),
                                        controller: _tfFirstName,
                                        keyboardType: TextInputType.text,
                                      ),
                                    ),
                                    Flexible(
                                      child: TextEditingRow(
                                        heading: trans("Last Name"),
                                        controller: _tfLastName,
                                        keyboardType: TextInputType.text,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.only(top: 5),
                              ),
                              Button.accent(
                                text: trans("Update Details"),
                                isLoading: isLocked('update_details'),
                                onPressed: () async {
                                  await lockRelease('update_details',
                                      perform: _updateDetails);
                                },
                              )
                            ],
                          ),
                          margin: EdgeInsets.all(8),
                          padding: EdgeInsets.all(8),
                        ),
                      ),
                    ],
                  ),
                )));
  }

  _updateDetails() async {
    String firstName = _tfFirstName.text;
    String lastName = _tfLastName.text;
    
    WPUserInfoUpdatedResponse? wpUserInfoUpdatedResponse;
    try {
      wpUserInfoUpdatedResponse = await WPJsonAPI.instance.api((request) =>
          request.wpUpdateUserInfo(firstName: firstName, lastName: lastName));
    } on Exception catch (e) {
      await showWpJsonApiError(context, e);
      return;
    }

    // Errors throw above
    if (wpUserInfoUpdatedResponse == null) return;

    showToastNotification(context,
        title: trans("Success"),
        description: trans("Account updated"),
        id: 'success');
    pop();
  }
}
