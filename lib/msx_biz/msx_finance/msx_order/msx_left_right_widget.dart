import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

class MSXLeftRightText extends StatelessWidget {
  //
  final String leftText;
  //
  final String rightText;
  //
  final TextStyle? rightStyle, leftStyle;
  //
  final GestureTapCallback? onTapValue;

  const MSXLeftRightText({
    super.key,
    required this.leftText,
    required this.rightText,
    this.rightStyle,
    this.leftStyle,
    this.onTapValue,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          leftText,
          style: leftStyle ?? context.h4(),
        ),
        InkWell(
          onTap: onTapValue,
          child: Container(
            decoration: BoxDecoration(
              border: onTapValue != null ? RDottedLineBorder(
                dottedLength: 3,
                dottedSpace: 2,
                bottom: BorderSide(
                  color: context.cvColors().textFirst,
                ),
              ) : null,
            ),
            child: Text(
                rightText,
                style: rightStyle ?? context.h4().copyWith(
                    color: context.cvColors().textFirst
                )
            ),
          ),
        )
      ],
    );
  }
}
