import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_drawer/msx_future_drawer_icon.dart';

/// 合约名称后的永续标签。行情列表和合约详情页顶部共用，避免底色和圆角各自漂移。
class MSXPerpetualBadge extends StatelessWidget {
  const MSXPerpetualBadge({
    super.key,
    required this.title,
    this.textStyle,
  });

  final String title;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    // 高 16、圆角 4、左右 4：灰底 bgGray，文字 textFirst 10 regular
    return Container(
      height: MSXUIConstants.px_16,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_4),
      decoration: BoxDecoration(
        color: context.cvColors().bgGray,
        borderRadius: const BorderRadius.all(
          Radius.circular(MSXUIConstants.radius4),
        ),
      ),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: textStyle ??
            context.cvColors().textFirst.s10W400.copyWith(height: 1.3),
      ),
    );
  }
}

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
  /// 旧对齐补偿，CryptoCell 已垂直居中，保留参数避免改动调用方
  final bool shouldAddSizedBox;
  final MSXJCDrawerIconType type;

  @override
  Widget build(BuildContext context) {
    // CryptoCell 永续标签：高 16、圆角 4、左右 4，灰底 bgGray + 主色 10 regular，与名称间距 4
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: nameMaxWidth ?? double.infinity,
          ),
          child: Text(
            leftTitle,
            maxLines: 1,
            textAlign: TextAlign.start,
            overflow: TextOverflow.ellipsis,
            style: leftTextStyle ?? context.cvColors().textFirst.s16W500,
          ),
        ),
        SizedBox(width: spacing ?? MSXUIConstants.px_4),
        MSXPerpetualBadge(
          title: rightTitle,
          textStyle: rightTextStyle,
        ),
        if (type != MSXJCDrawerIconType.none) ...[
          const SizedBox(width: MSXUIConstants.px_4),
          _buildPairStateWidget(context, type),
        ],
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
        return const SizedBox();
    }
  }
}
