import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '/config/design.dart';
import '/resources/themes/color_styles.dart';
import '/resources/themes/default_text_theme.dart';
import 'package:nylo_framework/nylo_framework.dart';

/* Base Theme Builder
|--------------------------------------------------------------------------
| Shared theme configuration for the light and dark themes.
| Theme Config - bootstrap/theme.dart
|-------------------------------------------------------------------------- */

ThemeData buildAppTheme(ColorStyles color, {required Brightness brightness}) {
  final bool isDark = brightness == Brightness.dark;

  TextTheme textTheme = getAppTextTheme(
      DesignConfig.appFont, defaultTextTheme.merge(_textTheme(color, isDark)));

  return ThemeData(
    useMaterial3: true,
    primaryColor: color.general.content,
    primaryColorLight: isDark ? null : color.general.primaryAccent,
    primaryColorDark: isDark ? color.general.content : null,
    focusColor: color.general.content,
    scaffoldBackgroundColor: color.general.background,
    hintColor: isDark ? null : color.general.primaryAccent,
    brightness: isDark ? Brightness.dark : null,
    dividerTheme:
        isDark ? null : DividerThemeData(color: Colors.grey[100]),
    appBarTheme: AppBarTheme(
      surfaceTintColor: Colors.transparent,
      backgroundColor: color.appBar.background,
      titleTextStyle:
          textTheme.titleLarge!.copyWith(color: color.appBar.content),
      iconTheme: IconThemeData(color: color.appBar.content),
      elevation: 1.0,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
    ),
    buttonTheme: ButtonThemeData(
      buttonColor:
          isDark ? color.general.primaryAccent : color.buttonContent,
      colorScheme: ColorScheme.light(primary: color.buttonBackground),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: color.general.content),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: TextButton.styleFrom(
          foregroundColor: color.buttonContent,
          backgroundColor: color.buttonBackground),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: color.bottomTabBar.background,
      unselectedIconTheme:
          IconThemeData(color: color.bottomTabBar.iconUnselected),
      selectedIconTheme:
          IconThemeData(color: color.bottomTabBar.iconSelected),
      unselectedLabelStyle:
          TextStyle(color: color.bottomTabBar.labelUnselected),
      selectedLabelStyle: TextStyle(color: color.bottomTabBar.labelSelected),
      selectedItemColor: color.bottomTabBar.labelSelected,
    ),
    textTheme: textTheme,
    colorScheme: isDark
        ? ColorScheme.dark(
            primary: color.general.primaryAccent,
            onSurface: Colors.black,
          )
        : ColorScheme.light(
            surface: color.general.background,
            onSecondary: Colors.white,
            primary: color.general.primaryAccent,
          ),
  );
}

/* Text Theme
|-------------------------------------------------------------------------*/

TextTheme _textTheme(ColorStyles colors, bool isDark) {
  Color content = colors.general.content;

  if (isDark) {
    TextTheme textTheme = const TextTheme()
        .apply(displayColor: content, bodyColor: content);
    return textTheme.copyWith(
        titleLarge: TextStyle(color: content.withValues(alpha: 0.8)),
        labelLarge: TextStyle(color: content.withValues(alpha: 0.8)),
        bodySmall: TextStyle(color: content.withValues(alpha: 0.8)),
        bodyMedium: TextStyle(color: content.withValues(alpha: 0.8)));
  }

  TextTheme textTheme = const TextTheme().apply(displayColor: content);
  return textTheme.copyWith(
      labelLarge: TextStyle(color: content.withValues(alpha: 0.8)));
}
