import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_meta_line.dart';

/// 麦点要闻盒：整组浅灰圆角卡，内部为「圆点 + 标题 + 时间」列表，条目间细分割线
/// 用于首页 Market News、Earnings & Events、Recaps & Weekly 等区块，以及详情页相关文章（不展示 meta）
class MSXNewsPointTextGroup extends StatelessWidget {
  final List<MSXNewsPointArticleItem> items;

  /// 为空时只展示标题，不展示 meta 行
  final MSXNewsPointMetaKind? metaKind;
  final ValueChanged<MSXNewsPointArticleItem>? onItemTap;

  const MSXNewsPointTextGroup({
    super.key,
    required this.items,
    this.metaKind,
    this.onItemTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();

    return Container(
      decoration: BoxDecoration(
        color: colors.bgSecond,
        borderRadius: BorderRadius.circular(12),
      ),
      // 设计稿内边距左右 16、上下 20：容器上下 12 + 行内上下 8 = 20，
      // 条目与分割线之间同为 16（行内 8 + 分割线上下各 8），保留整行点击区域
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Divider(
                    height: 0.5, thickness: 0.5, color: colors.borderSubtle),
              ),
            _TextGroupRow(
              item: items[i],
              metaKind: metaKind,
              onTap: onItemTap == null ? null : () => onItemTap!(items[i]),
            ),
          ],
        ],
      ),
    );
  }
}

/// 要闻盒单行：圆点与标题首行对齐，标题最多 2 行，时间另起一行
class _TextGroupRow extends StatelessWidget {
  final MSXNewsPointArticleItem item;
  final MSXNewsPointMetaKind? metaKind;
  final VoidCallback? onTap;

  const _TextGroupRow({
    required this.item,
    this.metaKind,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              // 圆点垂直位置对齐标题首行中线（行高 20）
              padding: const EdgeInsets.only(top: 8, right: 8),
              child: Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.textFirst,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.textFirst,
                      fontSize: 14,
                      height: 20 / 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (metaKind != null) ...[
                    const SizedBox(height: 6),
                    MSXNewsPointMetaLine(
                      item: item,
                      kind: metaKind!,
                      color: colors.textSecond,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
