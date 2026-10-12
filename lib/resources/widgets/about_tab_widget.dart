//  WooGym
//
//  Created by Anthony Gordon.
//  2025, WooSignal Ltd. All rights reserved.
//

//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.

import 'package:flutter/material.dart';
import '/app/controllers/dashboard_controller.dart';
import 'package:nylo_framework/nylo_framework.dart';

import 'app_version_widget.dart';

class AboutTab extends StatefulWidget {
  AboutTab({super.key, required this.controller});

  /// The location / website / contact actions live on [DashboardController] so
  /// the dashboard and this tab share one implementation.
  final DashboardController controller;

  @override
  AboutTabState createState() => AboutTabState();
}

class AboutTabState extends NyState<AboutTab> {
  @override
  Widget view(BuildContext context) {
    return ListView(
      physics: NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      children: ListTile.divideTiles(
          context: context,
          color: Colors.grey.shade100,
          tiles: [
            ListTile(
              title: Text("Location".tr()).fontWeightBold(),
              subtitle: Text("Find us on Google Maps".tr()),
              trailing: Icon(Icons.arrow_forward_ios),
              onTap: widget.controller.showLocationOnGoogleMaps,
            ),
            ListTile(
              title: Text("Website".tr()).fontWeightBold(),
              subtitle: Text("Check out our website".tr()),
              trailing: Icon(Icons.arrow_forward_ios),
              onTap: widget.controller.showWebsite,
            ),
            ListTile(
              title: Text("Contact us".tr()).fontWeightBold(),
              subtitle: Text("Got a question? Get in touch".tr()),
              trailing: Icon(Icons.arrow_forward_ios),
              onTap: widget.controller.showContactUsModal,
            ),
            AppVersionWidget().paddingOnly(left: 16, top: 16, bottom: 8),
          ]).toList(),
    );
  }
}
