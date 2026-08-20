import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

/// 分割线
class MSXCommonDividerLine extends StatelessWidget {
  final Color? color;
  final double? lineHeight;

  const MSXCommonDividerLine({super.key, this.color, this.lineHeight});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: lineHeight ?? MSXUIConstants.px_0_5,
      color: color ?? context.cvColors().borderSubtle,
    );
  }
}
