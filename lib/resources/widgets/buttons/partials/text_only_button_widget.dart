import 'package:flutter/material.dart';
import '/resources/widgets/buttons/abstract/app_button.dart';

/// Text only button.
/// Styled to match the pre-v7 WooSignal `LinkButton`: a full-width transparent
/// row of the default `bodyLarge` text, 55/49pt tall.
class TextOnlyButton extends StatefulAppButton {
  final Color? contentColor;
  final bool underline;

  TextOnlyButton({
    super.key,
    required super.text,
    super.onPressed,
    super.submitForm,
    super.onFailure,
    super.showToastError = true,
    super.isLoading,
    super.loadingStyle,
    super.animationStyle,
    super.splashStyle,
    this.contentColor,
    this.underline = false,
    super.width,
    super.height,
  });

  @override
  Widget buildButton(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      width: width ?? double.infinity,
      height: StatefulAppButton.responsiveHeight(context),
      color: Colors.transparent,
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: contentColor == null && !underline
              ? theme.textTheme.bodyLarge
              : theme.textTheme.bodyLarge!.copyWith(
                  color: contentColor,
                  decoration: underline ? TextDecoration.underline : null,
                  decorationColor: contentColor,
                ),
        ),
      ),
    );
  }
}
