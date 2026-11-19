import 'package:skeletonizer/skeletonizer.dart';
import 'package:msx/msx_common/msx_common_export.dart';

/// 活动判断和首次资产查询共用总资产布局，结果确认前不出现占位金额。
class MSXHomeBalanceSkeleton extends StatelessWidget {
  const MSXHomeBalanceSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    Widget bar(double width, double height) => Skeleton.leaf(
            child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: colors.divideSecondLine,
            borderRadius: BorderRadius.circular(4),
          ),
        ));

    // 左侧对应标题、金额和折合法币，右侧对应添加资金按钮。
    // 外边距和行高沿用真实资产区域，正资产返回时保持后续内容位置稳定。
    // 与行情列表、编辑自选的骨架共用分隔线色及透明度，避免白色实心骨条过亮。
    return Skeletonizer(
      effect: ShimmerEffect(
        baseColor: colors.divideSecondLine.withValues(alpha: 0.3),
        highlightColor: colors.divideSecondLine.withValues(alpha: 0.1),
        duration: const Duration(milliseconds: 1200),
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bar(130, 14),
                  const SizedBox(height: 4),
                  SizedBox(
                      height: 40,
                      child: Align(
                          alignment: Alignment.centerLeft,
                          child: bar(160, 32))),
                  bar(120, 16),
                  const SizedBox(height: 4),
                ],
              ),
            ),
            Padding(
                padding: const EdgeInsets.only(bottom: 20), child: bar(76, 32)),
          ],
        ),
      ),
    );
  }
}
