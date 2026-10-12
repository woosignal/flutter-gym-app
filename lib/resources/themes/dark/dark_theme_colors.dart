import 'package:flutter/material.dart';
import '/resources/themes/color_styles.dart';
import 'package:nylo_framework/nylo_framework.dart';

/* Dark Theme Colors
|-------------------------------------------------------------------------- */

class DarkThemeColors extends ColorStyles {
  // general
  @override
  GeneralColors get general => const GeneralColors(
        background: Color(0xff161c20),
        content: Color(0xFFE1E1E1),
        primaryAccent: Color(0xffa0baff),
        surface: Colors.white70,
        surfaceContent: Colors.black,
      );

  // app bar
  @override
  AppBarColors get appBar => const AppBarColors(
        background: Color(0xff2a343c),
        content: Colors.white,
      );

  // bottom tab bar
  @override
  BottomTabBarColors get bottomTabBar => const BottomTabBarColors(
        background: Color(0xFF232c33),
        iconSelected: Colors.white70,
        iconUnselected: Colors.white60,
        labelSelected: Colors.white,
        labelUnselected: Colors.white54,
      );

  // buttons
  @override
  Color get buttonBackground => const Color(0xffd8d8d8);
  @override
  Color get buttonContent => Colors.black87;

  @override
  Color get buttonSecondaryBackground => Colors.grey.shade800;
  @override
  Color get buttonSecondaryContent => Colors.white70;

  // toast notification
  @override
  Color get toastNotificationBackground => const Color(0xff3e4447);
}
