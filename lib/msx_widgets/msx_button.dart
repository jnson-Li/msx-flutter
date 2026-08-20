import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_debounce_button.dart';
import 'package:getwidget/getwidget.dart';

/// 带有 4 大小的圆角 button
class MSXSquareJCButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String text;
  final Color? backgroundColor;
  final Color? textColor;
  final double? fontSize;
  final double? height;

  const MSXSquareJCButton(
    this.text, {
    required this.onPressed,
    Key? key,
    this.backgroundColor,
    this.textColor,
    this.fontSize,
    this.height,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GFButton(
      onPressed: onPressed,
      fullWidthButton: true,
      color: backgroundColor ?? context.cvColors().main,
      size: height ?? GFSize.LARGE,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 4),
        child: AutoSizeText(maxLines: 1, text),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 0),
      disabledColor: context.cvColors().mainA20,
      textStyle: TextStyle(
          fontSize: fontSize ?? 15,
          height: 1.1,
          fontFamily: "Switzer",
          fontWeight: FontWeight.w500,
          color: onPressed == null
              ? context.cvColors().textBlackA40
              : textColor ?? context.cvColors().textBlack),
      shape: GFButtonShape.pills,
      borderShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}

// rounded button
class MSXRoundedButton extends StatelessWidget {
  const MSXRoundedButton(
    this.text, {
    super.key,
    this.onPressed,
    this.backgroundColor,
    this.borderColor,
    this.textColor,
    this.fontSize,
    this.borderRadius = 8,
    this.boxShadow,
    this.height,
  });

  final String text;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? textColor;
  final double? fontSize;
  final double borderRadius;
  final List<BoxShadow>? boxShadow;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final borderColor = this.borderColor;
    return MSXDebounceButton(
      onPressed: onPressed,
      child: Container(
        height: height ?? 48,
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: backgroundColor ?? context.cvColors().main,
          borderRadius: BorderRadius.circular(borderRadius),
          border: borderColor != null
              ? Border.fromBorderSide(BorderSide(color: borderColor))
              : null,
          boxShadow: boxShadow,
        ),
        child: AutoSizeText(
          text,
          minFontSize: 8,
          maxLines: 1,
          style: TextStyle(
              fontSize: fontSize ?? 16,
              fontFamily: 'Switzer',
              fontWeight: MSXFontWeightXT.medium,
              color: textColor ?? context.cvColors().textIconStaticButtonText),
        ),
      ),
    );
  }
}
