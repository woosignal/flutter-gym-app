import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import '/bootstrap/extensions.dart';
import '/resources/widgets/app_loader_widget.dart';
import '/resources/widgets/buttons/abstract/app_button.dart';

/// Secondary button.
/// Styled to match the pre-v7 WooSignal `SecondaryButton`: the theme's
/// `buttonSecondaryBackground`/`buttonSecondaryContent` colours, a 4pt radius
/// with a 1.5pt white border, a 55/49pt height and a bold `bodyLarge` label.
class SecondaryButton extends StatefulAppButton {
  final Color? backgroundColor;
  final Color? contentColor;

  SecondaryButton({
    super.key,
    required super.text,
    super.onPressed,
    super.submitForm,
    super.onFailure,
    super.showToastError = true,
    super.isLoading,
    super.loadingStyle,
    super.width,
    super.height,
    super.animationStyle,
    super.splashStyle,
    this.contentColor,
    this.backgroundColor,
  });

  @override
  Widget buildButton(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color bgColor =
        backgroundColor ?? context.color.buttonSecondaryBackground;

    return Container(
      width: width ?? double.infinity,
      height: StatefulAppButton.responsiveHeight(context),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4.0),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Center(
        child: isLoading
            ? AppLoaderWidget()
            : AutoSizeText(
                text,
                style: theme.textTheme.bodyLarge!.copyWith(
                    color: contentColor ?? context.color.buttonSecondaryContent,
                    fontWeight: FontWeight.bold),
                maxLines: StatefulAppButton.responsiveMaxLines(context),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
              ),
      ),
    );
  }
}
