import '/app/controllers/account_order_detail_controller.dart';
import '/app/controllers/book_a_class_controller.dart';
import '/app/controllers/dashboard_controller.dart';
import '/app/controllers/login_controller.dart';
import '/app/controllers/profile_controller.dart';
import '/app/controllers/register_controller.dart';

import '/app/models/user.dart';
import '/app/networking/api_service.dart';

/* Model Decoders
|--------------------------------------------------------------------------
| Model decoders are used in 'app/networking/' for morphing json payloads
| into Models.
|
| Learn more https://nylo.dev/docs/7.x/decoders#model-decoders
|-------------------------------------------------------------------------- */

final Map<Type, dynamic> modelDecoders = {
  Map<String, dynamic>: (data) => Map<String, dynamic>.from(data),

  List<User>: (data) =>
      List.from(data).map((json) => User.fromJson(json)).toList(),
  //
  User: (data) => User.fromJson(data),

  // User: (data) => User.fromJson(data),
};

/* API Decoders
| -------------------------------------------------------------------------
| API decoders are used when you need to access an API service using the
| 'api' helper. E.g. api<MyApiService>((request) => request.fetchData());
|
| Learn more https://nylo.dev/docs/7.x/decoders#api-decoders
|-------------------------------------------------------------------------- */

final Map<Type, dynamic> apiDecoders = {
  ApiService: () => ApiService(),

  // ...
};

/* Controller Decoders
| -------------------------------------------------------------------------
| Controller are used in pages.
|
| Learn more https://nylo.dev/docs/7.x/controllers
|-------------------------------------------------------------------------- */
final Map<Type, dynamic> controllers = {
  LoginController: () => LoginController(),
  RegisterController: () => RegisterController(),
  ProfileController: () => ProfileController(),
  DashboardController: () => DashboardController(),
  BookAClassController: () => BookAClassController(),
  AccountOrderDetailController: () => AccountOrderDetailController(),

  // ...
};
