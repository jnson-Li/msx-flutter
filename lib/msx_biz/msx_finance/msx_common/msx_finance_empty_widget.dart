import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';

class MSXFinanceEmptyWidget extends StatelessWidget {
  const MSXFinanceEmptyWidget({
    super.key,
    this.prompt,
    this.imagePath,
    this.top = 40,
    this.bottom = 0,
    this.iconTitleSpacing = 0,
    this.isCenter = false
  });

  /// 提示语
  final String? prompt;
  // 图片
  final String? imagePath;
  ///该组件距离上的距离
  final double? top;
  ///
  final double? bottom;
  ///图片和文字的上下间距
  final double? iconTitleSpacing;
  ///
  final bool isCenter;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
        width: double.infinity,
        child: Column(
            mainAxisAlignment: isCenter ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              SizedBox(height: top),
              SvgPicture.asset(imagePath ?? context.asset("assets/finance/empty.svg")),
              SizedBox(height: iconTitleSpacing),
              Text(prompt ?? context.l10n().no_data, style: context.h4()),
              SizedBox(height: bottom),
            ]
        )
    );
  }
}
