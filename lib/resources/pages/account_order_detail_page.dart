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
import '/app/controllers/account_order_detail_controller.dart';
import '/bootstrap/helpers.dart';
import '/resources/widgets/safearea_widget.dart';
import '/resources/widgets/woosignal_ui.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:woosignal/models/response/order.dart';

class AccountOrderDetailPage
    extends NyStatefulWidget<AccountOrderDetailController> {
  static RouteView path = ("/account-order-detail", (_) => AccountOrderDetailPage());

  AccountOrderDetailPage() : super(child: () => _AccountOrderDetailPageState());
}

class _AccountOrderDetailPageState extends NyPage<AccountOrderDetailPage> {
  /// Shown full-page while `get init` runs, and whenever `setLoading()` is set
  /// on this page. Uses the app's own spinner so every loading surface matches.
  @override
  LoadingStyle get loadingStyle =>
      LoadingStyle.normal(child: Scaffold(body: Center(child: AppLoaderWidget())));


  @override
  get init => () async {
    await widget.controller.fetchOrder();
  };

  @override
  Widget view(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: Container(
          child: IconButton(
            icon: Icon(Icons.arrow_back_ios),
            onPressed: () => pop(),
          ),
          margin: EdgeInsets.only(left: 0),
        ),
        title: afterNotNull(widget.controller.order,
            child: () => Text(
                "${trans("Order").capitalize()} #${widget.controller.orderId.toString()}"),
            loading: SizedBox.shrink()),
        centerTitle: true,
      ),
      resizeToAvoidBottomInset: false,
      body: SafeAreaWidget(child: afterLoad(child: () {
        if (widget.controller.order == null) {
          return Container(
            child: Center(
              child: Text("No orders found".tr()),
            ),
          );
        }
        Order order = widget.controller.order!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                "${trans("Date Ordered").capitalize()}: ${DateTime.parse(order.dateCreated!).toDateString()}",
              ),
            ),
            Container(
              margin: EdgeInsets.only(top: 10, bottom: 10),
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Flexible(
                    child: Text("${trans("Ships to").capitalize()}:"),
                  ),
                  Flexible(
                    child: Text(
                      [
                        [order.shipping!.firstName, order.shipping!.lastName]
                            .where((t) => t != null)
                            .toList()
                            .join(" "),
                        order.shipping!.address1,
                        order.shipping!.address2,
                        order.shipping!.city,
                        order.shipping!.state,
                        order.shipping!.postcode,
                        order.shipping!.country,
                      ]
                          .where((t) => (t != "" && t != null))
                          .toList()
                          .join("\n"),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                boxShadow: (Theme.of(context).brightness == Brightness.light)
                    ? wsBoxShadow()
                    : null,
                color: (Theme.of(context).brightness == Brightness.light)
                    ? Colors.white
                    : Color(0xFF2C2C2C),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemBuilder: (cxt, i) {
                  LineItems lineItem = order.lineItems![i];
                  return Card(
                    child: ListTile(
                      contentPadding:
                          EdgeInsets.only(top: 5, bottom: 5, left: 8, right: 6),
                      title: Container(
                        decoration: BoxDecoration(
                          border: Border(
                            bottom:
                                BorderSide(color: Color(0xFFFCFCFC), width: 1),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                lineItem.name!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              formatStringCurrency(total: lineItem.price)
                                  .capitalize(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Text(
                                  formatStringCurrency(
                                    total: lineItem.total,
                                  ),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium!
                                      .copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                  textAlign: TextAlign.left,
                                ),
                                Text(
                                  "x${lineItem.quantity.toString()}",
                                  style: Theme.of(context).textTheme.bodyLarge,
                                  textAlign: TextAlign.left,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                itemCount: (order.lineItems ?? []).length,
              ),
            ),
          ],
        );
      })),
    );
  }
}
