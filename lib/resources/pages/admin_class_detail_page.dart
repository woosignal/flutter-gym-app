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
import '/bootstrap/helpers.dart';
import '/resources/widgets/safearea_widget.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:woosignal/models/response/product.dart';
import '/app/models/class_booking.dart';
import '/app/networking/woogym_api_service.dart';
import '/bootstrap/wp_json_api_errors.dart';

class AdminClassDetailPage extends NyStatefulWidget {
  static RouteView path = ("/admin-class-detail", (_) => AdminClassDetailPage());

  AdminClassDetailPage() : super(child: () => _AdminClassDetailPageState());
}

class _AdminClassDetailPageState extends NyPage<AdminClassDetailPage> {
  /// Shown full-page while `get init` runs, and whenever `setLoading()` is set
  /// on this page. Uses the app's own spinner so every loading surface matches.
  @override
  LoadingStyle get loadingStyle =>
      LoadingStyle.normal(child: Scaffold(body: Center(child: AppLoaderWidget())));

  List<ClassParticipant> _participants = [];

  /// False when the store refused or couldn't be reached.
  bool _loaded = false;

  Product? get _product {
    dynamic data = widget.data();
    return data['product'];
  }
  
  String? get _day {
    dynamic data = widget.data();
    return data['day'];
  }

  /// Participants come from the store (WooGym plugin 1.1.0+), which checks
  /// the member is an app admin. WooSignal only shows a member their own
  /// orders.
  @override
  get init => () async {
    int? productId = _product?.id;
    String? day = _day;
    if (productId == null || day == null) return;

    try {
      List<ClassParticipant>? participants = await WooGymApiService()
          .classParticipants(productId: productId, date: day);
      if (participants != null) {
        _participants = participants;
        _loaded = true;
      }
    } on Exception catch (e) {
      // An expired session logs the member out.
      await showWpJsonApiError(context, e);
    }
  };

  @override
  Widget view(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _product?.name ?? "",
          style: textTheme.headlineMedium,
        ),
      ),
      body: SafeAreaWidget(
        child: afterLoad(child: () {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      Text("Participants".tr(),
                          style: textTheme.headlineMedium),
                      Text(_loaded
                              ? "${"Total Participants".tr()}: ${_participants.length}"
                              : "Participants could not be loaded".tr())
                          .paddingOnly(bottom: 10),
                    ],
                  ),
                  Icon(
                    Icons.person,
                    size: 40,
                    color: ThemeColorResolver.get(context).general.primaryAccent,
                  ),
                ],
              ),
              Expanded(
                child: CollectionView<ClassParticipant>.separated(
                  builder: (context, item) {
                    final ClassParticipant participant = item.data;
                    return InkWell(
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        margin: EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.all(Radius.circular(20)),
                          color: Colors.grey.shade50,
                        ),
                        child: ListTile(
                          title: Text(participant.name).fontWeightBold(),
                          subtitle: Text([participant.phone, participant.email]
                              .where((value) => value.isNotEmpty)
                              .join(" / ")),
                          trailing: Icon(Icons.check),
                        ),
                      ),
                    );
                  },
                  separatorBuilder: (context, index) {
                    return Divider();
                  },
                  data: () async {
                    return _participants;
                  },
                  empty: Container(
                    child: Text(
                      "No Participants".tr(),
                    ),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
