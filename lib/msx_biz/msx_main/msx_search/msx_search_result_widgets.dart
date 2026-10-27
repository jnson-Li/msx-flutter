import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_quota_coin_icon.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'msx_search_item_widget.dart';
import 'msx_search_empty_state.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// 内容搜索展示模型：保留详情标识，接口没有日期时不展示时间。
class MSXSearchArticleData {
  const MSXSearchArticleData(
      {required this.title, required this.date, this.metadata = const {}});
  final String title;
  final String date;
  final Map<String, dynamic> metadata;
}

/// 麦点和公告共用发布时间：时间戳显示到分钟，null 或非法值不占用时间区域。
String msxSearchPublishTime(dynamic value) {
  final timestamp = value is int
      ? value
      : value is String
          ? int.tryParse(value.trim())
          : null;
  if (timestamp == null) return '';
  // 兼容秒和毫秒时间戳，转换为设备本地时间；范围校验避免异常日期。
  final milliseconds =
      timestamp.abs() < 100000000000 ? timestamp * 1000 : timestamp;
  if (milliseconds <= 0 || milliseconds > 253402300799999) return '';
  final date = DateTime.fromMillisecondsSinceEpoch(milliseconds);
  if (date.year < 1 || date.year > 9999) return '';
  String pad(int part) => part.toString().padLeft(2, '0');
  // 固定数字格式与设计稿一致，不依赖当前语言的日期格式初始化。
  return '${date.year.toString().padLeft(4, '0')}-${pad(date.month)}-${pad(date.day)} '
      '${pad(date.hour)}:${pad(date.minute)}';
}

/// 关键词作为普通文本匹配，忽略大小写，不把用户输入当作正则表达式。
class MSXSearchHighlightedText extends StatelessWidget {
  const MSXSearchHighlightedText(
      {super.key,
      required this.text,
      required this.keyword,
      required this.style,
      this.maxLines});
  final String text;
  final String keyword;
  final TextStyle style;
  final int? maxLines;

  static List<TextSpan> spans(
      String text, String keyword, TextStyle style, Color color) {
    final query = keyword.trim();
    if (query.isEmpty) return [TextSpan(text: text)];
    final matches =
        RegExp(RegExp.escape(query), caseSensitive: false).allMatches(text);
    final result = <TextSpan>[];
    var cursor = 0;
    // 保留所有命中前后的原文，命中片段仅变色，不截断或修改搜索词。
    for (final match in matches) {
      if (match.start > cursor) {
        result.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      result.add(TextSpan(
          text: text.substring(match.start, match.end),
          style: style.copyWith(color: color)));
      cursor = match.end;
    }
    if (cursor < text.length) {
      result.add(TextSpan(text: text.substring(cursor)));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) => Text.rich(
      TextSpan(
          style: style,
          children: spans(text, keyword, style, context.cvColors().textBrand)),
      maxLines: maxLines,
      overflow: maxLines == null ? TextOverflow.clip : TextOverflow.ellipsis);
}

/// 搜索分类标签共用控制器，支持点击、左右滑动及“查看更多”切换目标分类。
class MSXSearchResultsLayout extends StatelessWidget {
  const MSXSearchResultsLayout(
      {super.key,
      required this.controller,
      required this.labels,
      required this.pages});
  final TabController controller;
  final List<String> labels;
  final List<Widget> pages;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TabBar(
          controller: controller,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          padding: const EdgeInsets.only(left: 8, right: 8),
          labelPadding: const EdgeInsets.symmetric(horizontal: 8),
          labelStyle: colors.textFirst.s16W500,
          unselectedLabelStyle: colors.textThird.s16W500,
          labelColor: colors.textFirst,
          unselectedLabelColor: colors.textThird,
          dividerHeight: 0,
          indicatorSize: TabBarIndicatorSize.label,
          indicator: MSXJCCustomIndicator(radius: 0, color: colors.textFirst),
          tabs: [
            for (var i = 0; i < labels.length; i++)
              Tab(
                  key: ValueKey('search-result-tab-$i'),
                  text: labels[i],
                  height: 44)
          ]),
      Expanded(child: TabBarView(controller: controller, children: pages)),
    ]);
  }
}

/// 分组标题与 16px 页面边距对齐，不增加分隔线或额外的“全部”标题。
class MSXSearchGroupHeading extends StatelessWidget {
  const MSXSearchGroupHeading(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Text(title, style: context.cvColors().textFirst.s14W600));
}

/// 麦点和公告共用标题+日期行；未接接口时传空列表，示例数据仅出现在测试。
class MSXSearchArticleList extends StatelessWidget {
  const MSXSearchArticleList(
      {super.key,
      required this.items,
      required this.keyword,
      this.heading,
      this.onTap});
  final List<MSXSearchArticleData> items;
  final String keyword;
  final String? heading;
  final ValueChanged<MSXSearchArticleData>? onTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const MSXSearchEmptyState();
    return ListView(children: [
      if (heading != null) MSXSearchGroupHeading(heading!),
      for (final item in items)
        MSXSearchArticleRow(
            item: item,
            keyword: keyword,
            onTap: onTap == null ? null : () => onTap!(item)),
    ]);
  }
}

class MSXSearchArticleRow extends StatelessWidget {
  const MSXSearchArticleRow(
      {super.key, required this.item, required this.keyword, this.onTap});
  final MSXSearchArticleData item;
  final VoidCallback? onTap;
  final String keyword;
  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 公告整行可点击；麦点未传回调时保持只展示，日期仍仅在接口提供时显示。
    return InkWell(
        onTap: onTap,
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MSXSearchHighlightedText(
                      text: item.title,
                      keyword: keyword,
                      style: colors.textFirst.s16W400.copyWith(height: 1.3)),
                  if (item.date.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(item.date,
                        style: colors.textSecond.s12W400.copyWith(height: 1.3)),
                  ],
                ])));
  }
}

/// 麦点和公告复用统一预览规则，只有超过三条时才提供分类入口。
class MSXSearchArticlePreview extends StatelessWidget {
  const MSXSearchArticlePreview(
      {super.key,
      required this.title,
      required this.items,
      required this.keyword,
      required this.onMore,
      this.onTap});
  final ValueChanged<MSXSearchArticleData>? onTap;
  final String title;
  final List<MSXSearchArticleData> items;
  final String keyword;
  final VoidCallback onMore;
  @override
  Widget build(BuildContext context) => MSXSearchGroupPreview(
      title: title,
      items: [
        for (final item in items)
          MSXSearchArticleRow(
              item: item,
              keyword: keyword,
              onTap: onTap == null ? null : () => onTap!(item))
      ],
      onMore: onMore);
}

/// 全部页各类型共用预览：空结果隐藏，最多展示三条，超过三条才显示查看更多。
class MSXSearchGroupPreview extends StatelessWidget {
  const MSXSearchGroupPreview(
      {super.key,
      required this.title,
      required this.items,
      required this.onMore});
  final String title;
  final List<Widget> items;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      MSXSearchGroupHeading(title),
      ...items.take(3),
      if (items.length > 3)
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Material(
                color: context.cvColors().bgInput,
                borderRadius: BorderRadius.circular(999),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                    key: ValueKey('search-more-$title'),
                    onTap: onMore,
                    child: SizedBox(
                        height: 40,
                        child: Center(
                            child: Text(context.l10n().view_more,
                                style:
                                    context.cvColors().textFirst.s14W500)))))),
    ]);
  }
}

/// 无排名行情结果行：复用币种图标、交易对标题及永续标签，右侧收藏与导航独立。
class MSXSearchMarketResultRow extends StatelessWidget {
  const MSXSearchMarketResultRow(
      {super.key,
      required this.item,
      required this.keyword,
      required this.onTap,
      required this.onFavorite,
      this.pending = false});
  final MSXSearchItemUiData item;
  final String keyword;
  final VoidCallback onTap;
  final ValueChanged<bool> onFavorite;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final isRwa = item.marketType == MSXKlineMarketType.stock;
    final isSpot = item.marketType == MSXKlineMarketType.spot ||
        item.marketType == MSXKlineMarketType.margin;
    final parts = item.marketName.split('_');
    // RWA 按接口展示名拆分主币和报价币，保留 .M 等名称及原有报价币样式。
    final separator = item.marketName.lastIndexOf('/');
    final title = isRwa
        ? (separator < 0
            ? item.marketName
            : item.marketName.substring(0, separator))
        : isSpot
            ? parts.first.toUpperCase()
            : item.marketName.replaceAll('_', '').toUpperCase();
    final quote = isRwa
        ? (separator < 0 ? null : item.marketName.substring(separator))
        : isSpot && parts.length > 1
            ? '/${parts.last.toUpperCase()}'
            : null;
    final perpetual = item.showPerpetualTag;
    final rate = item.ticker;
    final change = rate == null
        ? '--'
        : '${rate > 0 ? '+' : ''}${(rate * 100).toStringAsFixed(2)}%';
    return InkWell(
        onTap: onTap,
        child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
                height: 60,
                child: Row(children: [
                  MSXQuotaCoinIcon(logo: item.imgUrl, symbol: title, size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        MSXCryptoCellTitle(
                            title: title,
                            quote: quote,
                            // 全部及分类结果共用标题高亮，主币和报价币均按普通文本忽略大小写匹配。
                            textSpanBuilder: (text, style) => TextSpan(
                                style: style,
                                children: MSXSearchHighlightedText.spans(
                                    text, keyword, style, colors.textBrand)),
                            tag: perpetual
                                ? context.l10n().market_future_swap_short
                                : null),
                        if (item.desc?.isNotEmpty ?? false)
                          MSXSearchHighlightedText(
                              text: item.desc!,
                              keyword: keyword,
                              style: colors.textSecond.s12W400
                                  .copyWith(height: 1.3),
                              maxLines: 1),
                      ])),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                      constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * .35),
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(item.price,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: colors.textFirst.s14W500),
                            Text(change,
                                style: (rate == null || rate == 0
                                        ? colors.textThird
                                        : rate > 0
                                            ? colors.positive
                                            : colors.negative)
                                    .s12W400),
                          ])),
                  const SizedBox(width: 16),
                  InkWell(
                      key: ValueKey('search-result-favorite-${item.symbol}'),
                      onTap: () {
                        if (!pending) onFavorite(!item.isFavorites);
                      },
                      child: SizedBox(
                          width: 20,
                          height: 44,
                          child: Center(
                              child: SvgPicture.asset(
                                  item.isFavorites
                                      ? 'assets/images/icon/favorite_fill.svg'
                                      : MSXCryptoCellVisual.starAsset,
                                  width: 20,
                                  height: 20,
                                  colorFilter: ColorFilter.mode(
                                      item.isFavorites
                                          ? colors.warning
                                          : colors.textSecond,
                                      BlendMode.srcIn))))),
                ]))));
  }
}
