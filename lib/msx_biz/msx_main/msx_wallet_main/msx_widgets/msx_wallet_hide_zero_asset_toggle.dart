import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dashed_underline_painter.dart';

/// 资产页「隐藏余额为0的资产」开关：勾选框切换隐藏，虚线文案点击弹出说明。
class MSXWalletHideZeroAssetToggle extends StatelessWidget {
  const MSXWalletHideZeroAssetToggle({
    super.key,
    required this.hideZeroAsset,
    required this.onToggle,
    required this.tips,
  });

  /// 当前是否已勾选隐藏
  final bool hideZeroAsset;

  /// 点击勾选框所在区域时切换隐藏
  final VoidCallback onToggle;

  /// 点击文案时弹窗展示的说明
  final String tips;

  @override
  Widget build(BuildContext context) {
    final title = context.l10n().wallet_hide_zero_asset;
    // 外层负责切换隐藏；文案自带 InkWell，点击时只弹说明，不触发切换。
    return InkWell(
      onTap: onToggle,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            context.asset(
              hideZeroAsset
                  ? MsximageAsset.assetSvgMsxIconsCommonSquareCheckedIcon
                  : MsximageAsset.assetSvgMsxIconsCommonSquareUncheckedIcon,
            ),
            width: MSXUIConstants.px_12,
            height: MSXUIConstants.px_12,
          ),
          const SizedBox(width: MSXUIConstants.px_4),
          Padding(
            padding: const EdgeInsets.only(bottom: 3.0),
            child: InkWell(
              onTap: () {
                showCommonTipsBottomSheetDialog(
                  context,
                  title: title,
                  content: tips,
                  useInverseButtonStyle: true,
                );
              },
              child: Stack(
                children: [
                  Text(title, style: context.cvColors().textFirst.s12W400),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: -1,
                    child: CustomPaint(
                      painter: MSXDashedUnderlinePainter(
                        color: context.cvColors().textFirst,
                        strokeWidth: 2,
                        dashWidth: 3,
                        dashSpace: 2,
                      ),
                      size: const Size(double.infinity, 1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
