import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_time_helper.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_cover_image.dart';

/// 按 meta 类型生成条目元信息文案，缺失的片段自动省略，不留多余分隔符
String msxNewsPointMetaText(
  BuildContext context,
  MSXNewsPointArticleItem item,
  MSXNewsPointMetaKind kind,
) {
  String join(List<String?> parts) => parts
      .where((part) => part != null && part.isNotEmpty)
      .cast<String>()
      .join(' · ');

  switch (kind) {
    case MSXNewsPointMetaKind.source:
      return join([
        item.source,
        MSXNewsPointTimeHelper.formatRelativeLocalized(context, item.ctime),
      ]);
    case MSXNewsPointMetaKind.author:
      return join([
        item.authorName,
        MSXNewsPointTimeHelper.formatRelativeLocalized(context, item.ctime),
      ]);
    case MSXNewsPointMetaKind.period:
      return join([item.source, item.periodText]);
    case MSXNewsPointMetaKind.clock:
      return MSXNewsPointTimeHelper.formatClock(item.ctime);
    case MSXNewsPointMetaKind.compact:
      return MSXNewsPointTimeHelper.formatCompactLocalized(context, item.ctime);
    case MSXNewsPointMetaKind.quarter:
      // 季度文案缺失时退回发布时间，避免整行空白
      return item.quarterText ??
          MSXNewsPointTimeHelper.formatCompactLocalized(context, item.ctime);
    case MSXNewsPointMetaKind.relative:
      return MSXNewsPointTimeHelper.formatRelativeLocalized(
          context, item.ctime);
  }
}

/// 条目元信息行：作者类型额外展示头像，其余为单行灰色文案
class MSXNewsPointMetaLine extends StatelessWidget {
  final MSXNewsPointArticleItem item;
  final MSXNewsPointMetaKind kind;

  /// 文案颜色，缺省为三级文字色；要闻盒按设计稿使用二级文字色
  final Color? color;

  const MSXNewsPointMetaLine({
    super.key,
    required this.item,
    required this.kind,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final text = msxNewsPointMetaText(context, item, kind);
    if (text.isEmpty) return const SizedBox.shrink();

    final label = Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
          color: color ?? colors.textThird, fontSize: 12, height: 16 / 12),
    );
    if (kind != MSXNewsPointMetaKind.author) return label;

    // 作者行：16px 圆形头像 + 作者名 · 相对时间
    return Row(
      children: [
        MSXNewsPointCoverImage(
          url: item.authorAvatarUrl,
          width: 16,
          height: 16,
          radius: 8,
        ),
        const SizedBox(width: 6),
        Flexible(child: label),
      ],
    );
  }
}
