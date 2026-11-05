import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// 列表骨架屏
class MSXSpotListSkeleton extends StatelessWidget {
  const MSXSpotListSkeleton({
    super.key,
    this.itemCount = 12,
    this.showTabHeader = true,
    this.isPopup = false,
  });

  /// 加载时展示的条目数量
  final int itemCount;

  /// 是否显示表头tab骨架
  final bool showTabHeader;

  /// 弹窗 loading 使用 layerModel，避免骨架底色落到页面 bgFirst
  final bool isPopup;

  @override
  Widget build(BuildContext context) {
    final Widget content = showTabHeader
        ? LayoutBuilder(
            builder: (context, constraints) {
              // 美股总览头部比一屏高时，榜单区域只剩几像素。
              // 表头骨架大约 30 高，再放进 Column 会从底部溢出。
              if (constraints.hasBoundedHeight && constraints.maxHeight < 32) {
                return const SizedBox.shrink();
              }
              return Column(
                children: [
                  Skeletonizer(
                    enabled: true,
                    effect: ShimmerEffect(
                      baseColor: context.cvColors().divideSecondLine.withValues(alpha: 0.3),
                      highlightColor:
                          context.cvColors().divideSecondLine.withValues(alpha: 0.1),
                      duration: const Duration(milliseconds: 1200),
                    ),
                    child: MSX_JuSpotTabHeaderSkeleton(isPopup: isPopup),
                  ),
                  Expanded(
                    child: _buildListView(context),
                  ),
                ],
              );
            },
          )
        : _buildListView(context);
    if (!isPopup) {
      return content;
    }
    return ColoredBox(
      color: context.cvColors().layerModel,
      child: content,
    );
  }

  Widget _buildListView(BuildContext context) {
    return ListView.builder(
      itemCount: itemCount,
      padding: EdgeInsets.zero,
      itemBuilder: (context, index) {
        return Skeletonizer(
          enabled: true,
          effect: ShimmerEffect(
            baseColor: context.cvColors().divideSecondLine.withValues(alpha: 0.3),
            highlightColor:
                context.cvColors().divideSecondLine.withValues(alpha: 0.1),
            duration: const Duration(milliseconds: 1200),
          ),
          child: MSX_JuSpotListSkeletonItem(isPopup: isPopup),
        );
      },
    );
  }
}

class MSX_JuSpotListSkeletonItem extends StatelessWidget {
  const MSX_JuSpotListSkeletonItem({super.key, this.isPopup = false});

  final bool isPopup;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: isPopup ? context.cvColors().layerModel : context.cvColors().bgFirst,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // 左侧区域：交易对名称 + 成交量信息
          SizedBox(
            width: 130,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 交易对名称行 (如: X/USDT)
                Row(
                  children: [
                    // 主币种名称
                    Skeleton.leaf(
                      child: Container(
                        height: 20,
                        width: 24,
                        decoration: BoxDecoration(
                          color: context.cvColors().divideSecondLine,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    // 分隔符 "/"
                    Skeleton.leaf(
                      child: Container(
                        height: 16,
                        width: 6,
                        decoration: BoxDecoration(
                          color: context.cvColors().divideSecondLine,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    // 计价币种
                    Skeleton.leaf(
                      child: Container(
                        height: 16,
                        width: 28,
                        decoration: BoxDecoration(
                          color: context.cvColors().divideSecondLine,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // 成交量行 (星标 + 成交量)
                Row(
                  children: [
                    // 星标图标占位
                    Skeleton.leaf(
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: context.cvColors().textSecond,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    // 成交量文字
                    Skeleton.leaf(
                      child: Container(
                        height: 16,
                        width: 40,
                        decoration: BoxDecoration(
                          color: context.cvColors().divideSecondLine,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Spacer(),

          // 中间价格区域
          SizedBox(
            width: 90,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // 主价格
                Skeleton.leaf(
                  child: Container(
                    height: 20,
                    width: 70,
                    decoration: BoxDecoration(
                      color: context.cvColors().divideSecondLine,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                // 折合价格
                Skeleton.leaf(
                  child: Container(
                    height: 16,
                    width: 60,
                    decoration: BoxDecoration(
                      color: context.cvColors().divideSecondLine,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          // 右侧涨跌幅按钮
          Skeleton.leaf(
            child: Container(
              width: 74,
              height: 32,
              decoration: BoxDecoration(
                color: context.cvColors().buttonDisabledColor,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Center(
                child: Skeleton.leaf(
                  child: Container(
                    height: 14,
                    width: 50,
                    decoration: BoxDecoration(
                      color: context.cvColors().white,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tab 表头骨架组件
class MSX_JuSpotTabHeaderSkeleton extends StatelessWidget {
  const MSX_JuSpotTabHeaderSkeleton({super.key, this.isPopup = false});

  final bool isPopup;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: isPopup ? context.cvColors().layerModel : context.cvColors().bgFirst,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Name 列
          Expanded(
            child: Row(
              children: [
                Skeleton.leaf(
                  child: Container(
                    height: 14,
                    width: 40,
                    decoration: BoxDecoration(
                      color: context.cvColors().divideSecondLine,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                // 排序箭头占位
                Skeleton.leaf(
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: context.cvColors().textSecond,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          // Vol 列
          Row(
            children: [
              Skeleton.leaf(
                child: Container(
                  height: 14,
                  width: 24,
                  decoration: BoxDecoration(
                    color: context.cvColors().divideSecondLine,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Skeleton.leaf(
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: context.cvColors().textSecond,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(width: 24),

          // Last Price 列
          Row(
            children: [
              Skeleton.leaf(
                child: Container(
                  height: 14,
                  width: 60,
                  decoration: BoxDecoration(
                    color: context.cvColors().divideSecondLine,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Skeleton.leaf(
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: context.cvColors().textSecond,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(width: 24),

          // Change 列
          Row(
            children: [
              Skeleton.leaf(
                child: Container(
                  height: 14,
                  width: 48,
                  decoration: BoxDecoration(
                    color: context.cvColors().divideSecondLine,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Skeleton.leaf(
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: context.cvColors().textSecond,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
