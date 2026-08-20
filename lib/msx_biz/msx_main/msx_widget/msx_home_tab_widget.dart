import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 首页底部导航子tab
class MSXHomeTabWidget extends StatelessWidget {
  final MSXNavItemData itemData;
  final bool isActive;
  final VoidCallback onTap;

  const MSXHomeTabWidget({required this.itemData, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
        child: Container(
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(context.asset(isActive ? itemData.activePath : itemData.path,
                    noDark: isActive)),
                const SizedBox(height: 1),
                Text(itemData.label,
                    textAlign: TextAlign.center,
                    style: isActive
                        ? context.cvColors().black.s10W500
                        : context.cvColors().textFirst.withValues(alpha: 0.4).s10W500)
              ],
            )).onTap(onTap));
  }
}

/// 导航项数据模型
class MSXNavItemData {
  final String path;
  final String activePath;
  final String label;

  const MSXNavItemData({
    required this.path,
    required this.activePath,
    required this.label,
  });
}
