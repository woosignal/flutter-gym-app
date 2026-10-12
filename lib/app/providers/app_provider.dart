import '/bootstrap/app_helper.dart';
import '/bootstrap/helpers.dart';
import '/bootstrap/wp_json_api_errors.dart';
import '/config/storage_keys.dart';
import '/config/toast_notification.dart';
import '/bootstrap/decoders.dart';
import '/config/design.dart';
import '/bootstrap/theme.dart';
import '/config/localization.dart';
import 'package:nylo_framework/nylo_framework.dart';

class AppProvider implements NyProvider {
  @override
  setup(Nylo nylo) async {
    await nylo.configure(
      localization: NyLocalizationConfig(
          languageCode: LocalizationConfig.languageCode,
          localeType: LocalizationConfig.localeType,
          assetsDirectory: LocalizationConfig.assetsDirectory),
      loader: DesignConfig.loader,
      logo: DesignConfig.logo,
      themes: appThemes,
      initialThemeId: 'default_light_theme',
      toastNotifications: ToastNotificationConfig.styles,
      modelDecoders: modelDecoders,
      controllers: controllers,
      apiDecoders: apiDecoders,
      authKey: StorageKeysConfig.authUser,
      syncKeys: StorageKeysConfig.syncedOnBoot,
      monitorAppUsage: false,
      showDateTimeInLogs: false,
      broadcastEvents: false,
      useErrorStack: true,
    );

    return nylo;
  }

  /// Runs after WoosignalProvider has set up WP JSON API, and before
  /// RouteProvider picks the first page.
  @override
  boot(Nylo nylo) async {
    if (AppHelper.instance.appConfig?.wpLoginEnabled == 1) {
      // Sessions saved before WP JSON API 5.0 (or with an expired token) can't
      // be used any more, so the member starts logged out.
      await clearExpiredWpSession();
      // A member who is still logged in: send their id and token with
      // WooSignal requests (their bookings).
      await syncWooSignalCustomer();
    }
  }
}
