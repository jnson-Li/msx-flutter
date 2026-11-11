import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

/// 麦点资讯骨架屏组件
/// 支持列表页骨架屏与详情页骨架屏两种形态
class MSXNewsPointSkeletonWidget extends StatelessWidget {
  /// 是否为详情页骨架屏（为 false 时渲染列表页骨架屏）
  final bool isDetail;

  const MSXNewsPointSkeletonWidget({
    Key? key,
    this.isDetail = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (isDetail) {
      return _buildDetailSkeleton(context);
    }
    return _buildListSkeleton(context);
  }

  /// 构建列表页骨架屏占位
  Widget _buildListSkeleton(BuildContext context) {
    final colors = context.cvColors();
    final placeholderColor = colors.borderSubtle.withValues(alpha: 0.12);

    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 8,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 模拟左侧封面图
              Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  color: placeholderColor,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(width: 16),

              // 模拟右侧标题、摘要和时间占位骨架条
              Expanded(
                child: SizedBox(
                  height: 104,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: double.infinity,
                        height: 20,
                        decoration: BoxDecoration(
                          color: placeholderColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      Container(
                        width: double.infinity,
                        height: 16,
                        decoration: BoxDecoration(
                          color: placeholderColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      Container(
                        width: 120,
                        height: 14,
                        decoration: BoxDecoration(
                          color: placeholderColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 构建文章详情页骨架屏占位
  Widget _buildDetailSkeleton(BuildContext context) {
    final colors = context.cvColors();
    final placeholderColor = colors.borderSubtle.withValues(alpha: 0.12);

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题骨架条（两行）
          Container(
            width: double.infinity,
            height: 26,
            decoration: BoxDecoration(
              color: placeholderColor,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: 200,
            height: 26,
            decoration: BoxDecoration(
              color: placeholderColor,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 20),

          // 来源与时间
          Container(
            width: 140,
            height: 14,
            decoration: BoxDecoration(
              color: placeholderColor,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 24),

          // 摘要卡片骨架
          Container(
            width: double.infinity,
            height: 60,
            decoration: BoxDecoration(
              color: placeholderColor,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 28),

          // 正文多行骨架条
          for (int i = 0; i < 10; i++) ...[
            Container(
              width: double.infinity,
              height: 18,
              decoration: BoxDecoration(
                color: placeholderColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
