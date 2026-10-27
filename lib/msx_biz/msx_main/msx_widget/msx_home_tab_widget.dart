import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 首页底部导航子tab
class MSXHomeTabWidget extends StatelessWidget {
  final MSXNavItemData itemData;
  final bool isActive;
  final VoidCallback onTap;

  const MSXHomeTabWidget({required this.itemData, required this.isActive, required this.onTap});

  bool get _isTrade => itemData.iconSize > 24;

  @override
  Widget build(BuildContext context) {
    final selectedColor = context.cvColors().textFirst;
    final unselectedColor = context.cvColors().textThird;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            SvgPicture.asset(
              context.asset(
                isActive ? itemData.activePath : itemData.path,
                noDark: isActive,
              ),
              width: itemData.iconSize,
              height: itemData.iconSize,
              fit: BoxFit.contain,
              colorFilter: _isTrade
                  ? null
                  : ColorFilter.mode(
                      isActive ? selectedColor : unselectedColor,
                      BlendMode.srcIn,
                    ),
            ),
            const SizedBox(height: 4),
            Text(
              itemData.label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.visible,
              textAlign: TextAlign.center,
              style: (isActive ? selectedColor : unselectedColor)
                  .s10W400
                  .copyWith(height: 1.3),
            ),
          ],
        ),
      ),
    );
  }
}

/// 导航项数据模型
class MSXNavItemData {
  final String path;
  final String activePath;
  final String label;
  final double iconSize;

  const MSXNavItemData({
    required this.path,
    required this.activePath,
    required this.label,
    this.iconSize = 24,
  });
}
