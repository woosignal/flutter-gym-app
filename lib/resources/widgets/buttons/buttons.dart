import '/resources/widgets/buttons/partials/accent_button_widget.dart';
import '/resources/widgets/buttons/partials/transparency_button_widget.dart';
import '/resources/widgets/buttons/partials/secondary_button_widget.dart';
import '/resources/widgets/buttons/partials/primary_button_widget.dart';
import '/resources/widgets/buttons/partials/text_only_button_widget.dart';
import '/resources/widgets/buttons/partials/gradient_button_widget.dart';
import '/resources/widgets/buttons/partials/rounded_button_widget.dart';
import '/resources/widgets/buttons/partials/outlined_button_widget.dart' as app;
import '/resources/widgets/buttons/partials/icon_button_widget.dart' as app;
import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
export 'package:nylo_framework/nylo_framework.dart'
    show ButtonAnimationStyle, ButtonSplashStyle, ButtonSplashType;

/// Default button height.
/// Note: the WooSignal-styled partials (primary / secondary / accent /
/// textOnly) size themselves responsively via
/// [StatefulAppButton.responsiveHeight] (55pt, or 49pt under 385pt wide) to
/// match the pre-v7 buttons, so this value only applies to the others.
final double _buttonHeight = 52.0;

class Button {
  /// Primary button
  static Widget primary({
    required String text,
    VoidCallback? onPressed,
    Function(dynamic error)? onFailure,
    bool showToastError = true,
    bool isLoading = false,
    Color? backgroundColor,
    Color? contentColor,
    double? width,
  }) {
    return PrimaryButton(
      text: text,
      onPressed: onPressed,
      onFailure: onFailure,
      showToastError: showToastError,
      isLoading: isLoading,
      loadingStyle: LoadingStyle.none(),
      backgroundColor: backgroundColor,
      contentColor: contentColor,
      width: width,
      animationStyle: ButtonAnimationStyle.clickable(),
    );
  }

  /// Secondary button
  static Widget secondary({
    required String text,
    VoidCallback? onPressed,
    Function(dynamic error)? onFailure,
    bool showToastError = true,
    bool isLoading = false,
    Color? backgroundColor,
    Color? contentColor,
    double? width,
  }) {
    return SecondaryButton(
      text: text,
      onPressed: onPressed,
      onFailure: onFailure,
      showToastError: showToastError,
      isLoading: isLoading,
      loadingStyle: LoadingStyle.none(),
      backgroundColor: backgroundColor,
      contentColor: contentColor,
      width: width,
      animationStyle: ButtonAnimationStyle.clickable(),
    );
  }

  /// Accent button
  static Widget accent({
    required String text,
    VoidCallback? onPressed,
    Function(dynamic error)? onFailure,
    bool showToastError = true,
    bool isLoading = false,
    Color? backgroundColor,
    Color? contentColor,
    double? width,
  }) {
    return AccentButton(
      text: text,
      onPressed: onPressed,
      onFailure: onFailure,
      showToastError: showToastError,
      isLoading: isLoading,
      loadingStyle: LoadingStyle.none(),
      backgroundColor: backgroundColor,
      contentColor: contentColor,
      width: width,
      animationStyle: ButtonAnimationStyle.clickable(),
    );
  }

  /// Outlined button
  static Widget outlined({
    required String text,
    VoidCallback? onPressed,
    Function(dynamic error)? onFailure,
    bool showToastError = true,
    Color? borderColor,
    Color? textColor,
    double? width,
  }) {
    return app.OutlinedButton(
      text: text,
      onPressed: onPressed,
      onFailure: onFailure,
      showToastError: showToastError,
      loadingStyle: LoadingStyle.skeletonizer(),
      borderColor: borderColor,
      textColor: textColor,
      width: width,
      animationStyle: ButtonAnimationStyle.clickable(),
      splashStyle: ButtonSplashStyle.highlight()
    );
  }

  /// Text only button
  static Widget textOnly({
    required String text,
    VoidCallback? onPressed,
    Function(dynamic error)? onFailure,
    bool showToastError = true,
    bool isLoading = false,
    Color? textColor,
    double? width,
  }) {
    return TextOnlyButton(
      text: text,
      onPressed: onPressed,
      onFailure: onFailure,
      showToastError: showToastError,
      isLoading: isLoading,
      loadingStyle: LoadingStyle.none(),
      contentColor: textColor,
      width: width,
      animationStyle: ButtonAnimationStyle.bounce(),
    );
  }

  /// Icon button
  static Widget icon({
    required String text,
    VoidCallback? onPressed,
    Function(dynamic error)? onFailure,
    bool showToastError = true,
    required Widget icon,
    Color? color,
    double? width,
  }) {
    return app.IconButton(
      text: text,
      onPressed: onPressed,
      onFailure: onFailure,
      showToastError: showToastError,
      loadingStyle: LoadingStyle.skeletonizer(),
      icon: icon,
      backgroundColor: color,
      width: width,
      height: _buttonHeight,
      animationStyle: ButtonAnimationStyle.clickable(),
      splashStyle: ButtonSplashStyle.highlight()
    );
  }

  /// Gradient button
  static Widget gradient({
    required String text,
    VoidCallback? onPressed,
    Function(dynamic error)? onFailure,
    bool showToastError = true,
    List<Color>? gradientColors,
    double? width,
  }) {
    return GradientButton(
      text: text,
      onPressed: onPressed,
      onFailure: onFailure,
      showToastError: showToastError,
      loadingStyle: LoadingStyle.skeletonizer(),
      gradientColors: gradientColors,
      width: width,
      height: _buttonHeight,
      animationStyle: ButtonAnimationStyle.clickable(),
      splashStyle: ButtonSplashStyle.highlight()
    );
  }

  /// Rounded button
  static Widget rounded({
    required String text,
    VoidCallback? onPressed,
    Function(dynamic error)? onFailure,
    bool showToastError = true,
    Color? backgroundColor,
    BorderRadius? borderRadius,
    double? width,
  }) {
    return RoundedButton(
      text: text,
      onPressed: onPressed,
      onFailure: onFailure,
      showToastError: showToastError,
      loadingStyle: LoadingStyle.skeletonizer(),
      backgroundColor: backgroundColor,
      borderRadius: borderRadius,
      width: width,
      height: _buttonHeight,
      animationStyle: ButtonAnimationStyle.clickable(),
      splashStyle: ButtonSplashStyle.highlight()
    );
  }

  /// Transparency button
  static Widget transparency({
    required String text,
    VoidCallback? onPressed,
    Function(dynamic error)? onFailure,
    bool showToastError = true,
    Color? color,
    double? width,
  }) {
    return TransparencyButton(
      text: text,
      onPressed: onPressed,
      onFailure: onFailure,
      showToastError: showToastError,
      loadingStyle: LoadingStyle.skeletonizer(),
      contentColor: color,
      width: width,
      height: _buttonHeight,
      animationStyle: ButtonAnimationStyle.clickable(),
      splashStyle: ButtonSplashStyle.highlight()
    );
  }
}
