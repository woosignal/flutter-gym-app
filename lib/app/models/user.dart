//  WooGym
//
//  Created by Anthony Gordon.
//  2025, WooSignal Ltd. All rights reserved.
//

//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.

import '/config/storage_keys.dart';
import 'package:nylo_framework/nylo_framework.dart';

class User extends Model {
  String? userId;
  String? token;
  bool? isAdmin;

  /// Slot `user.save()` writes to - the same one `Auth` stores the session in
  /// (`configure(authKey: StorageKeysConfig.authUser)`).
  static final StorageKey key = StorageKeysConfig.authUser;

  User() : super(key: key);
  User.fromUserAuthResponse({this.userId, this.token}) : super(key: key);

  @override
  toJson() => {"token": token, "user_id": userId};

  fromJson(dynamic data) {
    token = data['token'];
    userId = data['user_id'];
  }

  User.fromJson(dynamic data) : super(key: key) {
    token = data['token'];
    userId = data['user_id'];
  }
}
