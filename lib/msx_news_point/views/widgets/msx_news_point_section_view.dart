import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_article_card.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_featured_list.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_section_header.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_text_group.dart';

/// 区块标题：接口名称优先；精选区块（非分类）与分类列表未返回时的 Market News 使用本地化文案
String msxNewsPointSectionTitle(
    BuildContext context, MSXNewsPointSection section) {
  if (section.title.isNotEmpty) return section.title;
  if (section.config.displayStyle == MSXNewsPointDisplayStyle.horizontal) {
    return context.l10n().news_point_featured;
  }
  if (section.config.isMarketFlash) {
    return context.l10n().news_point_market_news;
  }
  return '';
}

/// 麦点首页单个区块：按分类配置选择横滑大卡、要闻盒或右图卡渲染，并按最大条数截断
class MSXNewsPointSectionView extends StatelessWidget {
  final MSXNewsPointSection section;
  final ValueChanged<MSXNewsPointArticleItem> onItemTap;
  final VoidCallback? onMore;

  const MSXNewsPointSectionView({
    super.key,
    required this.section,
    required this.onItemTap,
    this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    final items = section.visibleArticles;
    if (items.isEmpty) return const SizedBox.shrink();
    final config = section.config;

    final Widget body;
    switch (config.displayStyle) {
      case MSXNewsPointDisplayStyle.horizontal:
        body = MSXNewsPointFeaturedList(items: items, onItemTap: onItemTap);
        break;
      case MSXNewsPointDisplayStyle.textGroup:
        body = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: MSXNewsPointTextGroup(
            items: items,
            metaKind: config.metaKind,
            onItemTap: onItemTap,
          ),
        );
        break;
      case MSXNewsPointDisplayStyle.vertical:
        // 右图卡纵向列表：条目间 16 留白，无分割线
        body = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(height: 16),
                MSXNewsPointArticleCard(
                  item: items[i],
                  metaKind: config.metaKind,
                  onTap: () => onItemTap(items[i]),
                ),
              ],
            ],
          ),
        );
        break;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MSXNewsPointSectionHeader(
            title: msxNewsPointSectionTitle(context, section), onMore: onMore),
        body,
      ],
    );
  }
}
