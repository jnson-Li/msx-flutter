import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

import 'package:msx/msx_widgets/msx_common_tips_bottom_sheet.dart';

/// 带underLine，带弹出框的text
class MSXCommonUnderLineText extends StatelessWidget {
  final String text;
  final String? alertTitle;
  final String? alertContent;
  final TextStyle? textStyle;
  final Color? underLineColor;

  /// 确认按钮使用黑色样式；默认仍为品牌绿，避免影响其它调用方
  final bool useInverseButtonStyle;

  const MSXCommonUnderLineText({
    super.key,
    required this.text,
    this.alertTitle,
    this.alertContent,
    this.textStyle,
    this.underLineColor,
    this.useInverseButtonStyle = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
        onTap: () {
          showCommonTipsBottomSheetDialog(context,
              title: alertTitle ?? context.l10n().hint,
              content: alertContent ?? '',
              useInverseButtonStyle: useInverseButtonStyle);
        },
        child: Container(
          decoration: BoxDecoration(
              border: RDottedLineBorder(
            dottedLength: 3,
            dottedSpace: 2,
            bottom: BorderSide(
              color: underLineColor ?? context.cvColors().textSecond,
            ),
          )),
          child: Text(
              textAlign: TextAlign.left,
              text,
              style: textStyle ?? context.cvColors().textThird.s12W500),
        ));
  }
}
