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
import 'package:wp_json_api/wp_json_api.dart';
import '/app/controllers/dashboard_controller.dart';
import '/bootstrap/helpers.dart';

import '/resources/pages/profile_page.dart';
import '/resources/widgets/about_tab_widget.dart';
import '/resources/widgets/book_a_class_widget.dart';
import '/resources/widgets/my_classes_widget.dart';
import '/resources/widgets/ny_tabbed_layout_widget.dart';
import '/resources/widgets/woosignal_ui.dart';
import 'package:nylo_framework/nylo_framework.dart';
import '/bootstrap/wp_json_api_errors.dart';
import 'package:woosignal/models/response/order.dart';
import 'package:wp_json_api/models/responses/wp_user_info_response.dart';

class DashboardPage extends NyStatefulWidget<DashboardController> {
  static RouteView path = ("/dashboard", (_) => DashboardPage());

  DashboardPage() : super(child: () => _DashboardPageState());
}

class _DashboardPageState extends NyPage<DashboardPage> {
  /// Shown full-page while `get init` runs, and whenever `setLoading()` is set
  /// on this page. Uses the app's own spinner so every loading surface matches.
  @override
  LoadingStyle get loadingStyle =>
      LoadingStyle.normal(child: Scaffold(body: Center(child: AppLoaderWidget())));

  WPUserInfoResponse? _wpUserInfoResponse;
  List<Order> _ordersUpcoming = [], _ordersPast = [], _allOrders = [];

  @override
  get init => () async {
    try {
      _wpUserInfoResponse = await wpFetchUserDetails();
    } on Exception catch (e) {
      // An expired session logs the member out.
      if (await showWpJsonApiError(context, e)) return;
    }

    // WooSignal answers with the logged in member's own orders (it checks
    // their token), whatever customer id is sent.
    String? userId = await WPJsonAPI.wpUserId();
    if (userId != null) {
      _allOrders = await appWooSignal(
          (api) => api.getOrders(customer: int.parse(userId)));
    }
    // order by class time
    for (var order in _allOrders) {
      if (order.classTime.isAfter(DateTime.now())) {
        _ordersUpcoming.add(order);
      } else {
        _ordersPast.add(order);
      }
    }

    _ordersUpcoming.sort((a, b) => a.classTime.compareTo(b.classTime));
    _allOrders = [
      ..._ordersUpcoming,
      ..._ordersPast,
    ];
  };

  @override
  Widget view(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: StoreLogo(
          height: 40,
          width: 40,
        ).paddingOnly(left: 10),
        title: Text(
          "Welcome back".tr(),
          style: textTheme.headlineMedium,
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () => routeTo(ProfilePage.path),
            icon: Icon(
              Icons.person,
              size: 30,
            ),
          )
        ],
      ),
      body: SafeArea(
        child: afterLoad(
          child: () => ListView(
            padding: EdgeInsets.zero,
            shrinkWrap: false,
            children: [
              Container(
                margin: EdgeInsets.only(top: 8),
                padding: EdgeInsets.only(left: 16, right: 16),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(20),
                      bottomRight: Radius.circular(20),
                    ),
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.shade100,
                        spreadRadius: 1,
                        blurRadius: 5,
                        offset: Offset(0, 3),
                      ),
                    ]),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          child: Icon(
                            Icons.person,
                            size: 40,
                            color: ThemeColorResolver.get(context).general.primaryAccent,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.all(Radius.circular(10)),
                          ),
                          padding: EdgeInsets.all(8),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if ((_wpUserInfoResponse?.data?.firstName ?? "")
                                .isNotEmpty)
                              Text("${_wpUserInfoResponse?.data?.firstName}",
                                      style: textTheme.headlineMedium)
                                  .paddingOnly(left: 10),
                            if ((_wpUserInfoResponse?.data?.firstName ?? "")
                                .isEmpty)
                              Text("My Account".tr(),
                                      style: textTheme.headlineMedium)
                                  .paddingOnly(left: 10),
                            Text(getEnv('APP_NAME') + " " + "member".tr(),
                                    style: textTheme.bodyLarge!
                                        .copyWith(color: Colors.grey.shade800))
                                .paddingOnly(left: 10),
                          ],
                        ).paddingOnly(left: 8)
                      ],
                    ).paddingOnly(bottom: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Container(
                          width: double.infinity,
                          child: Column(
                            children: [
                              Text("Upcoming Classes".tr(),
                                  style: textTheme.bodyLarge),
                              Text(_ordersUpcoming.length.toString(),
                                  style: textTheme.headlineMedium),
                            ],
                          ),
                        ).flexible(),
                        Container(
                          width: double.infinity,
                          child: Column(
                            children: [
                              Text("Past Classes".tr(),
                                  style: textTheme.bodyLarge),
                              Text(_ordersPast.length.toString(),
                                  style: textTheme.headlineMedium),
                            ],
                          ),
                        ).flexible(),
                      ],
                    )
                        .withDivider(endIndent: 10, indent: 10)
                        .paddingSymmetric(vertical: 16),
                  ],
                ),
              ),
              BookAClass(),
              NyTabbedLayoutTwo(
                tabs: ["My Classes".tr(), "About".tr()],
                widgets: [
                  MyClasses(
                    orders: _allOrders,
                  ),
                  AboutTab(controller: widget.controller)
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
