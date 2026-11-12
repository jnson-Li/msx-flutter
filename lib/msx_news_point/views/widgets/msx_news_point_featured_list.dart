import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_time_helper.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_cover_image.dart';

/// 麦点横向滑动大卡列表（Featured Insights）
/// 卡宽按设计稿 280 / 390 屏宽等比缩放，露出下一张卡片的一部分提示可滑动
class MSXNewsPointFeaturedList extends StatelessWidget {
  final List<MSXNewsPointArticleItem> items;
  final ValueChanged<MSXNewsPointArticleItem>? onItemTap;

  const MSXNewsPointFeaturedList({
    super.key,
    required this.items,
    this.onItemTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 设计稿：390 屏宽下卡宽 280、封面 280 × 187
    final cardWidth = MediaQuery.sizeOf(context).width * 280 / 390;
    final coverHeight = cardWidth * 187 / 280;

    // 横向列表需要固定高度：封面 + 3 段 12 间距 + 标题两行(16×1.3×2) + 摘要两行(12×1.3×2) + 时间(12×1.3)，
    // 合计约 124.4，取 128 留出舍入余量；文字部分随系统字号缩放
    return SizedBox(
      height: coverHeight + MediaQuery.textScalerOf(context).scale(128),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final item = items[index];
          final abstractText = item.abstractText;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onItemTap == null ? null : () => onItemTap!(item),
            child: SizedBox(
              width: cardWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MSXNewsPointCoverImage(
                    url: item.coverImgUrl,
                    width: cardWidth,
                    height: coverHeight,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.textFirst,
                      fontSize: 16,
                      height: 1.3,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (abstractText != null && abstractText.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      abstractText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textSecond,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    MSXNewsPointTimeHelper.formatAbsolute(item.ctime),
                    style: TextStyle(color: colors.textThird, fontSize: 11),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
