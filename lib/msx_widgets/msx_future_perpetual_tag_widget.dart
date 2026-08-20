import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_drawer/msx_future_drawer_search_list_item.dart';

/// 合约币对名称 + Perpetual简写标签样式
class MSXPerpetualTagWidget extends StatelessWidget {
  const MSXPerpetualTagWidget(
      {super.key,
      this.nameMaxWidth,
      required this.leftTitle,
      this.leftTextStyle,
      this.rightTextStyle,
      this.spacing,
      required this.rightTitle,
      this.shouldAddSizedBox = false,
      this.type = MSXJCDrawerIconType.none});

  final double? nameMaxWidth;
  final String leftTitle;
  final double? spacing;
  final String rightTitle;
  final TextStyle? leftTextStyle;
  final TextStyle? rightTextStyle;
  final bool shouldAddSizedBox;
  final MSXJCDrawerIconType type;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          constraints: nameMaxWidth == null
              ? null
              : BoxConstraints(maxWidth: nameMaxWidth!),
          alignment: Alignment.centerLeft,
          // color: Colors.blue,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                leftTitle,
                maxLines: 1,
                textAlign: TextAlign.start,
                overflow: TextOverflow.ellipsis,
                style: leftTextStyle ?? context.cvColors().textFirst.s16W500,
              ),
            ],
          ),
        ),
        SizedBox(width: spacing ?? 2),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Visibility(
              visible: shouldAddSizedBox, // s16W500这个字体对不齐，需要特殊处理
              child: const SizedBox(height: 2),
            ),
            Container(
              height: 16,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: context.cvColors().bgSecond,
                // color: Colors.red,
                borderRadius: const BorderRadius.all(
                  Radius.circular(3),
                ),
              ),
              child: Text(
                rightTitle,
                textAlign: TextAlign.center,
                style: rightTextStyle ?? context.cvColors().textThird.s10W400,
              ),
            ),
          ],
        ),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Visibility(
              visible: shouldAddSizedBox, // s16W500这个字体对不齐，需要特殊处理
              child: const SizedBox(height: 2),
            ),
            _buildPairStateWidget(context, type),
          ],
        ),
      ],
    );
  }

  Widget _buildPairStateWidget(BuildContext context, MSXJCDrawerIconType type) {
    switch (type) {
      case MSXJCDrawerIconType.hotIcon:
        return getImgWidget(context, isHot: true);
      case MSXJCDrawerIconType.newIcon:
        return getImgWidget(context, isHot: false);
      case MSXJCDrawerIconType.allIcon:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            getImgWidget(context, isHot: true),
            getImgWidget(context, isHot: false)
          ],
        );
      default:
        return SizedBox();
    }
  }
}
