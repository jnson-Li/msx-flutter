import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_common/msx_common_export.dart';

/// 盈利涨幅小图标
class MSXEventGainIcon extends StatelessWidget {
  /// 是否盈利
  final bool isGain;

  const MSXEventGainIcon({super.key, required this.isGain});

  @override
  Widget build(BuildContext context) {
    // 根据用户涨跌颜色偏好设置获取对应颜色
    final upColor = context.cvColors().positive;
    final downColor = context.cvColors().negative;

    return Container(
      decoration: BoxDecoration(
        color: isGain ? upColor : downColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Center(
        child: SvgPicture.asset(
          isGain ? MsximageAsset.assetSvgMsxEventGainUp : MsximageAsset.assetSvgMsxEventGainDown,
        ),
      ),
    );
  }
}
