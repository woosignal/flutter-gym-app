import 'package:nylo_framework/nylo_framework.dart';
import 'package:flutter_app/app/providers/app_provider.dart';
import 'package:flutter_app/app/providers/event_provider.dart';
import 'package:flutter_app/app/providers/route_provider.dart';

/// Providers the test suite boots.
///
/// This is `lib/bootstrap/providers.dart` minus the three that need something a
/// test machine does not have:
///
/// * `WoosignalProvider` - `setup()` calls `WooSignal.instance.init()` and
///   `getApp()`, both live HTTP requests to woosignal.com.
/// * `FirebaseProvider` / `PushNotificationsProvider` - real Firebase and
///   local-notification platform services.
///
/// Everything the widgets under test rely on - themes, storage keys, toast
/// styles, model decoders, the router and the event bus - comes from the three
/// providers below.
final Map<Type, NyProvider> testProviders = {
  AppProvider: AppProvider(),
  RouteProvider: RouteProvider(),
  EventProvider: EventProvider(),
};
