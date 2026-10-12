import 'package:flutter/material.dart';
import '../../../bootstrap/app_helper.dart';
import '/resources/themes/color_styles.dart';
import 'package:nylo_framework/nylo_framework.dart';

/* Light Theme Colors
|--------------------------------------------------------------------------
| Colours prefixed with `_remote` come from the WooSignal app config
| (AppHelper.instance.appConfig!.themeColors!['light']), so they stay
| runtime getters rather than const values.
|-------------------------------------------------------------------------- */

class LightThemeColors extends ColorStyles {

  /// Local defaults, byte-identical to the stub `WoosignalProvider` seeds
  /// before the remote config arrives. Used when the WooSignal boot call has
  /// not run yet or failed, so a missing app config cannot take the theme -
  /// and with it every button and app bar - down with it.
  static const Map<String, int> _fallback = {
    'background': 0xFFFFFFFF,
    'primary_text': 0xFF000000,
    'button_background': 0xFF529cda,
    'button_text': 0xFFFFFFFF,
    'app_bar_background': 0xFFFFFFFF,
    'app_bar_text': 0xFF3a3d40,
  };

  /// Reads a hex colour out of the remote WooSignal theme config.
  Color _remote(String key) {
    dynamic value = AppHelper.instance.appConfig?.themeColors?['light']?[key];
    if (value is int) {
      return Color(value);
    }
    if (value is String) {
      int? parsed = int.tryParse(value);
      if (parsed != null) {
        return Color(parsed);
      }
    }
    return Color(_fallback[key]!);
  }

  // general
  @override
  GeneralColors get general => GeneralColors(
        background: _remote('background'),
        content: _remote('primary_text'),
        primaryAccent: const Color(0xFF0045a0),
        surface: Colors.black,
        surfaceContent: Colors.black,
      );

  // app bar
  @override
  AppBarColors get appBar => AppBarColors(
        background: _remote('app_bar_background'),
        content: _remote('app_bar_text'),
      );

  // bottom tab bar
  @override
  BottomTabBarColors get bottomTabBar => const BottomTabBarColors(
        background: Colors.white,
        iconSelected: Colors.blue,
        iconUnselected: Colors.black54,
        labelSelected: Colors.black,
        labelUnselected: Colors.black45,
      );

  // buttons
  @override
  Color get buttonBackground => _remote('button_background');
  @override
  Color get buttonContent => _remote('button_text');

  @override
  Color get buttonSecondaryBackground => Colors.black;
  @override
  Color get buttonSecondaryContent => Colors.white;

  // toast notification
  @override
  Color get toastNotificationBackground => Colors.white;
}
