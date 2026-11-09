import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_widget/msx_fav_edit_list_content_item.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_widget/msx_fav_edit_list_header.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// 编辑自选列表骨架屏：数据返回前占位，扫光效果与行情列表骨架一致。
class MSXFavEditListSkeleton extends StatelessWidget {
  const MSXFavEditListSkeleton({super.key, this.itemCount = 10});

  /// 占位行数量
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 与行情列表骨架使用同一套扫光配置
    return Skeletonizer(
      enabled: true,
      effect: ShimmerEffect(
        baseColor: colors.divideSecondLine.withValues(alpha: 0.3),
        highlightColor: colors.divideSecondLine.withValues(alpha: 0.1),
        duration: const Duration(milliseconds: 1200),
      ),
      // 骨架行不可滚动、不可交互，超出屏幕的部分直接裁剪
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: itemCount,
        itemExtent: MSXFavEditListContentItem.itemHeight,
        itemBuilder: (context, index) => const _MSXFavEditSkeletonItem(),
      ),
    );
  }
}

/// 单行占位：左侧复选框 + 币对名称，右侧置顶 / 排序图标，布局与真实 cell 对齐。
class _MSXFavEditSkeletonItem extends StatelessWidget {
  const _MSXFavEditSkeletonItem();

  Widget _block(BuildContext context, double width, double height,
      {double radius = 4}) {
    return Skeleton.leaf(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: context.cvColors().divideSecondLine,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.cvColors().bgFirst,
      padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
      child: Row(
        children: [
          // 左侧：复选框 + 币对名称
          _block(context, MSXUIConstants.px_16, MSXUIConstants.px_16,
              radius: 3),
          const SizedBox(width: MSXUIConstants.px_12),
          _block(context, 80, 18),
          const Spacer(),
          // 右侧：置顶、排序两列图标，宽度与表头操作列一致
          SizedBox(
            width: MSXFavEditListHeader.actionColumnWidth,
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: _block(
                        context, MSXUIConstants.px_20, MSXUIConstants.px_20),
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: _block(
                        context, MSXUIConstants.px_20, MSXUIConstants.px_20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
