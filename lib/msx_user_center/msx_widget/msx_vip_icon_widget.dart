import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_common/msx_common_export.dart';

/// 会员等级图标
class MSXVipIconWidget extends StatelessWidget{

  final int vipLevel;

  const MSXVipIconWidget(this.vipLevel);

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      context.assetNoDark(_getAssetsPath(vipLevel)),
      width: 57,
      fit: BoxFit.fitWidth,
    );
  }

  /// 根据会员等级获取资源文件
  String _getAssetsPath(int vipLevel) {
    switch (vipLevel) {
      case 0:
        return MsximageAsset.assetPngMsxUserVipLevel0;
      case 1:
        return MsximageAsset.assetPngMsxUserVipLevel1;
      case 2:
        return MsximageAsset.assetPngMsxUserVipLevel2;
      case 3:
        return MsximageAsset.assetPngMsxUserVipLevel3;
      case 4:
        return MsximageAsset.assetPngMsxUserVipLevel4;
      case 5:
        return MsximageAsset.assetPngMsxUserVipLevel5;
      case 6:
        return MsximageAsset.assetPngMsxUserVipLevel6;
      case 7:
        return MsximageAsset.assetPngMsxUserVipLevel7;
    }
    if (vipLevel > 7)
      return MsximageAsset.assetPngMsxUserVipLevel7;
    else
      return MsximageAsset.assetPngMsxUserVipLevel0;
  }
}