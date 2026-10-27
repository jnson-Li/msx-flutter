import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/main.dart';

class MSXEmptyDataWidget extends StatelessWidget {
  const MSXEmptyDataWidget({
    super.key,
    this.prompt,
    this.icon,
    this.top = 120,
    this.bottom = 0,
    this.drawablePadding = 8,
    this.imgWidth,
    this.imgHeight,
    this.isCenter = false,
    this.bgColor = Colors.transparent,
    this.textStyle,
  });

  /// 提示语
  final String? prompt;

  ///该组件距离上的距离
  final double? top;

  final double? bottom;

  ///图片和文字的上下间距
  final double? drawablePadding;

  final bool isCenter;
  final String? icon;
  final Color? bgColor;
  final double? imgWidth;
  final double? imgHeight;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return Container(
        width: double.infinity,
        color: bgColor,
        child: Column(
            mainAxisAlignment:
                isCenter ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              SizedBox(height: top),
              SvgPicture.asset(
                icon ??
                    context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
                width: imgWidth ?? 56,
                height: imgHeight ?? 56,
                fit: BoxFit.fill,
              ),
              SizedBox(height: drawablePadding),
              Text(prompt ?? context.l10n().no_data,
                  style: textStyle ?? context.cvColors().textFirst.s14W400),
              SizedBox(height: bottom),
            ]));
  }
}

/// 资产为空时带增加资产提示和跳转入口的占位widget
class MSXEmptyAssetsWidget extends StatelessWidget {
  const MSXEmptyAssetsWidget({
    super.key,
    this.tip,
    this.subTip,
    this.icon,
    this.top = 10,
    this.bottom = 20,
    this.drawablePadding = 8,
    this.imgWidth,
    this.imgHeight,
    required this.onTapIncrease,
    required this.onTapTransfer,
  });

  /// 提示语
  final String? tip;
  final String? subTip;

  ///该组件距离上的距离
  final double? top;

  final double? bottom;

  ///图片和文字的上下间距
  final double? drawablePadding;

  final String? icon;

  // 点击充值
  final VoidCallback onTapIncrease;

  // 点击划转
  final VoidCallback onTapTransfer;

  final double? imgWidth;
  final double? imgHeight;

  /// 底部按钮
  Widget _buildBtn(BuildContext context, String btnText) {
    return Container(
        constraints: const BoxConstraints(minWidth: 100),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(8),
        ),
        alignment: Alignment.center,
        child: Text(btnText, style: context.cvColors().textFirst.s12W400));
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
        width: double.infinity,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          SizedBox(height: top),
          SvgPicture.asset(
            icon ?? context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
            width: imgWidth ?? 56,
            height: imgHeight ?? 56,
            fit: BoxFit.fill,
          ),
          SizedBox(height: drawablePadding),
          Text(tip ?? context.l10n().no_available_assets,
              style: context.cvColors().textFirst.s14W500),
          Text(subTip ?? context.l10n().no_assets_tip,
              textAlign: TextAlign.center,
              style: context.cvColors().textSecond.s12W400),
          const SizedBox(height: 20),
          // 空资产入口按渠道配置决定是否显示划转；单按钮时仍撑满可用宽度。
          Row(
            children: [
              Expanded(
                child: _buildBtn(context, context.l10n().increase_assets)
                    .onTap(onTapIncrease),
              ),
              if (Global.channelConfigModel?.appConfig?.showTransfer == true) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: _buildBtn(context, context.l10n().app_common_transfer)
                      .onTap(onTapTransfer),
                ),
              ],
            ],
          ),
          SizedBox(height: bottom),
        ])).paddingSymmetric(horizontal: 38);
  }
}
