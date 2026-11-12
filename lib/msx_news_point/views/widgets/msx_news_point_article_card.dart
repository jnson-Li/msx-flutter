import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_cover_image.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_meta_line.dart';

/// 右图卡缩略图统一尺寸（设计稿标注 120 × 96）
const double kMSXNewsPointThumbWidth = 120;
const double kMSXNewsPointThumbHeight = 96;

/// 麦点左文右图文章卡片
/// 首页右图卡区块、Section 列表页与搜索结果共用：标题 1 行、摘要 2 行、meta 行，文本列与缩略图垂直居中
class MSXNewsPointArticleCard extends StatelessWidget {
  final MSXNewsPointArticleItem item;
  final MSXNewsPointMetaKind metaKind;
  final VoidCallback? onTap;

  const MSXNewsPointArticleCard({
    super.key,
    required this.item,
    required this.metaKind,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final abstractText = item.abstractText;

    // 卡片布局：左侧文本列自适应宽度，右侧固定尺寸缩略图，两者垂直居中、间距 16
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.textFirst,
                    fontSize: 16,
                    height: 1.3,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (abstractText != null && abstractText.isNotEmpty) ...[
                  const SizedBox(height: 8),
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
                const SizedBox(height: 8),
                MSXNewsPointMetaLine(item: item, kind: metaKind),
              ],
            ),
          ),
          const SizedBox(width: 16),
          MSXNewsPointCoverImage(
            url: item.coverImgUrl,
            width: kMSXNewsPointThumbWidth,
            height: kMSXNewsPointThumbHeight,
          ),
        ],
      ),
    );
  }
}
