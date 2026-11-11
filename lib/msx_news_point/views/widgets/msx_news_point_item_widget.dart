import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_time_helper.dart';

/// 麦点文章列表条目卡片组件
/// 结构对齐 RN：左侧 104x104 圆角封面图，右侧纵向排布标题、两行摘要及相对发布时间
class MSXNewsPointItemWidget extends StatelessWidget {
  final MSXNewsPointArticleItem item;
  final VoidCallback? onTap;

  const MSXNewsPointItemWidget({
    Key? key,
    required this.item,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final coverUrl = item.coverImgUrl;

    // 文章卡片整体横向布局：左侧封面图，右侧文本内容区
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 左侧封面图片区域：固定 104x104，圆角 10px
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 104,
                height: 104,
                color: colors.borderSubtle.withValues(alpha: 0.12),
                child: coverUrl != null && coverUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: coverUrl,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: colors.borderSubtle.withValues(alpha: 0.12),
                        ),
                        errorWidget: (context, url, error) => Center(
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            color: colors.textSecond,
                            size: 28,
                          ),
                        ),
                      )
                    : Center(
                        child: Icon(
                          Icons.image_outlined,
                          color: colors.textSecond,
                          size: 28,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 16),

            // 右侧文本区域：纵向撑开，依次排布标题、双行摘要与时间
            Expanded(
              child: SizedBox(
                height: 104,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // 文章标题：单行截断
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textFirst,
                        fontSize: 16,
                        height: 22 / 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    // 摘要文本：两行高度固定并截断
                    if (item.abstractText != null &&
                        item.abstractText!.isNotEmpty)
                      Text(
                        item.abstractText!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.textSecond,
                          fontSize: 12,
                          height: 16 / 12,
                        ),
                      )
                    else
                      const Spacer(),

                    // 发布时间：友好时间格式
                    Text(
                      MSXNewsPointTimeHelper.formatLocalized(
                          context, item.ctime),
                      style: TextStyle(
                        color: colors.textThird,
                        fontSize: 12,
                        height: 16 / 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
