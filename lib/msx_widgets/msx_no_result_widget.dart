import 'package:flutter/material.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXNoResultWidget extends StatelessWidget {
  const MSXNoResultWidget({
    super.key,
    this.prompt,
    this.top = 120,
    this.bottom = 0,
    this.drawablePadding = 8,
  });

  /// 提示语
  final String? prompt;

  ///该组件距离上的距离
  final double? top;

  final double? bottom;

  ///图片和文字的上下间距
  final double? drawablePadding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        children: [
          SizedBox(height: top),
          SvgPicture.asset(
            context.asset(
              MsximageAsset.assetSvgMsxIconsNoResult,
            ),
            width: 78,
            height: 78,
            fit: BoxFit.fill,
          ),
          SizedBox(height: drawablePadding),
          Text(
            prompt ?? context.l10n().market_search_no_results,
            style: context.cvColors().textFirst.s14W500,
          ),
          SizedBox(height: bottom),
        ],
      ),
    );
  }
}
