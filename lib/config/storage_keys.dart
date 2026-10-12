import 'package:nylo_framework/nylo_framework.dart';

/* Storage Keys
|--------------------------------------------------------------------------
| Storage keys are used to read and write to local storage.
| E.g. static final StorageKey coins = "SK_COINS";
| String coins = await StorageKeysConfig.coins.read();
|
| Learn more: https://nylo.dev/docs/7.x/storage#storage-keys
|-------------------------------------------------------------------------- */

final class StorageKeysConfig {
  // Define the keys you want to be synced on boot
  static syncedOnBoot() => () async {
        return [
          authUser,
          cart,
          customerBillingDetails,
          customerShippingDetails,
          userType
        ];
      };

  // static final StorageKey auth = getEnv('SK_USER', defaultValue: 'SK_USER');
  //
  // static final StorageKey bearerToken = 'SK_BEARER_TOKEN';

  static final StorageKey authUser = "DEFAULT_SP_USER";
  static final StorageKey cart = "CART_SESSION";
  static final StorageKey customerBillingDetails = "CS_BILLING_DETAILS";
  static final StorageKey customerShippingDetails = "CS_SHIPPING_DETAILS";
  static final StorageKey userType = "USER_TYPE";

}
