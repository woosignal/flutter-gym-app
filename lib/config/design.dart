import 'package:flutter/material.dart';
import '/resources/widgets/loader_widget.dart';
import '/resources/widgets/logo_widget.dart';
import 'package:google_fonts/google_fonts.dart';

/* Design
|--------------------------------------------------------------------------
| Contains App Font + Widgets used in the Nylo.
| Learn more: https://nylo.dev/docs/7.x/themes-and-styling#design
| -------------------------------------------------------------------------
| You can access these config values throughout your app using:
| `DesignConfig.appFont`, `DesignConfig.logo`, etc.
|-------------------------------------------------------------------------- */

final class DesignConfig {
  /* Font
  |--------------------------------------------------------------------------
  | Uses Google Fonts - https://pub.dev/packages/google_fonts
  | You can use any font from Google Fonts library.
  | e.g. GoogleFonts.lato();
  |-------------------------------------------------------------------------- */
  static final TextStyle appFont = GoogleFonts.outfit();

  /* App Logo
  |--------------------------------------------------------------------------
  | This is the logo for your application.
  | Use the Logo() widget or Nylo.getAppLogo() display your logo.
  | File: resources/widgets/logo_widget.dart
  |-------------------------------------------------------------------------- */
  static final Widget logo = const Logo();

  /* Loader
  |--------------------------------------------------------------------------
  | This is the loading widget for your application.
  | Use the Loader() widget or Nylo.getAppLoader() display your loader.
  | File: resources/widgets/loader_widget.dart
  |-------------------------------------------------------------------------- */
  static final Widget loader = const Loader();

  /* Toast Notification
  |--------------------------------------------------------------------------
  | Toast notification styles are defined in config/toast_notification.dart
  | and registered with Nylo via configure(toastNotifications: ...).
  |-------------------------------------------------------------------------- */
}
