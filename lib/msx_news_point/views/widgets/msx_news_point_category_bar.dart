import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

/// 麦点分类选择行：左侧「当前分类 ⌄」打开分类弹窗，右侧搜索入口
class MSXNewsPointCategoryBar extends StatelessWidget {
  /// 分类行固定高度，分类弹窗据此对齐覆盖位置
  static const double height = 44;

  final String title;
  final VoidCallback onCategoryTap;

  /// 为空时不展示搜索入口
  final VoidCallback? onSearchTap;

  const MSXNewsPointCategoryBar({
    super.key,
    required this.title,
    required this.onCategoryTap,
    this.onSearchTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return SizedBox(
      height: height,
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onCategoryTap,
                child: Padding(
                  padding: const EdgeInsets.only(left: 16, right: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.textFirst,
                            fontSize: 16,
                            height: 1.3,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.keyboard_arrow_down,
                          size: 20, color: colors.textFirst),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (onSearchTap != null)
            IconButton(
              onPressed: onSearchTap,
              icon: Icon(Icons.search, size: 20, color: colors.textFirst),
            ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

/// 首屏加载时为分类标题和搜索入口预留同样的空间。
class MSXNewsPointCategoryBarSkeleton extends StatelessWidget {
  const MSXNewsPointCategoryBarSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final color = context.cvColors().borderSubtle;
    return SizedBox(
      height: MSXNewsPointCategoryBar.height,
      child: Padding(
        padding: const EdgeInsets.only(left: 16, right: 18),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const SizedBox(width: 76, height: 14),
            ),
            DecoratedBox(
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: const SizedBox.square(dimension: 20),
            ),
          ],
        ),
      ),
    );
  }
}
