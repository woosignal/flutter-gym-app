import 'package:nylo_framework/nylo_framework.dart';

/// Interface for your base styles.
/// Add more styles here and then implement in
/// light_theme_colors.dart and dark_theme_colors.dart.

abstract class ColorStyles extends ThemeColor {
  /// Available styles

  /// Colors for general use.
  @override
  GeneralColors get general;

  /// Colors for the app bar.
  @override
  AppBarColors get appBar;

  /// Colors for the bottom tab bar.
  @override
  BottomTabBarColors get bottomTabBar;

  // buttons
  Color get buttonBackground;
  Color get buttonContent;

  Color get buttonSecondaryBackground;
  Color get buttonSecondaryContent;

  // toast notification
  Color get toastNotificationBackground;

  // e.g. add a new style
  // Uncomment the below:
  // Color get iconBackground;

  // Then implement in color in:
  // /resources/themes/light/light_theme_colors
  // /resources/themes/dark/dark_theme_colors
}
