import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_quota_coin_icon.dart';
import 'msx_search_history_widget.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'msx_search_item_widget.dart';
import 'msx_search_repository.dart';

/// 默认搜索页：历史标签和热门行情共用滚动区域，收藏按钮与行情导航独立。
class MSXSearchDefaultView extends StatefulWidget {
  const MSXSearchDefaultView({
    super.key,
    required this.history,
    required this.items,
    required this.onClear,
    required this.onTap,
    required this.onFavorite,
    required this.hotLoading,
    this.pendingSymbols = const {},
    this.onKeywordTap,
  });
  final List<MSXHomeSearchHistoryItem> history;
  final List<MSXSearchItemUiData> items;
  final bool hotLoading;
  final VoidCallback onClear;
  final ValueChanged<MSXSearchItemUiData> onTap;
  final void Function(MSXSearchItemUiData, bool) onFavorite;
  final Set<String> pendingSymbols;
  final ValueChanged<String>? onKeywordTap;

  @override
  State<MSXSearchDefaultView> createState() => _MSXSearchDefaultViewState();
}

class _MSXSearchDefaultViewState extends State<MSXSearchDefaultView> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final history = expanded ? widget.history : widget.history.take(9);
    // 历史为空时省略该区域；超过九条时可展开，列表随系统字体和宽度换行。
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        if (widget.history.isNotEmpty) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n().lasted_look,
                  style: colors.textFirst.s14W600,
                ),
              ),
              InkWell(
                key: const ValueKey('search-history-clear'),
                onTap: widget.onClear,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: SvgPicture.asset(
                    'assets/images/icon/search_default_delete.svg',
                    width: 18,
                    height: 18,
                    colorFilter: ColorFilter.mode(
                      colors.textThird,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final item in history)
                MSXSearchHistoryItemWidget(
                  data: item,
                  isPopClick: false,
                  bizType: MSXBizType.spot,
                  compact: true,
                  onKeywordTap: widget.onKeywordTap,
                ),
              if (widget.history.length > 9)
                InkWell(
                  key: const ValueKey('search-history-expand'),
                  onTap: () => setState(() => expanded = !expanded),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colors.bgSecond,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: SvgPicture.asset(
                      expanded
                          ? 'assets/images/icon/chevron_up.svg'
                          : 'assets/images/icon/search_default_down.svg',
                      width: 16,
                      height: 16,
                      colorFilter: ColorFilter.mode(
                        colors.textFirst,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            context.l10n().search_tob_tab,
            style: colors.textFirst.s14W600,
          ),
        ),
        // 骨架仅占热门行区域，已有行情时继续展示列表，历史区域仍可操作。
        if (widget.hotLoading && widget.items.isEmpty)
          Column(
            children: List.filled(5, const _MSXSearchHotSkeletonRow()),
          ).intoShimmer(context)
        else
          for (var i = 0; i < widget.items.length; i++)
            MSXSearchHotItem(
              item: widget.items[i],
              index: i,
              pending: widget.pendingSymbols.contains(widget.items[i].symbol),
              onTap: () => widget.onTap(widget.items[i]),
              onFavorite: (value) => widget.onFavorite(widget.items[i], value),
            ),
      ],
    );
  }
}

class _MSXSearchHotSkeletonRow extends StatelessWidget {
  const _MSXSearchHotSkeletonRow();

  @override
  Widget build(BuildContext context) {
    // 对齐热门行情行的序号、币种图标、双行文本和收藏列。
    return const SizedBox(
      height: 60,
      child: Row(
        children: [
          Bone(width: 12, height: 10, indentEnd: 20),
          Bone.circle(size: 24, indentEnd: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Bone(width: 82, height: 12),
                SizedBox(height: 6),
                Bone(width: 56, height: 10),
              ],
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Bone(width: 56, height: 12),
              SizedBox(height: 6),
              Bone(width: 40, height: 10),
            ],
          ),
          SizedBox(width: 16),
          Bone.square(size: 20),
        ],
      ),
    );
  }
}

/// 热门币种行：24px 动态图标、名称与全称、报价、涨跌幅和 20px 收藏图标。
class MSXSearchHotItem extends StatelessWidget {
  const MSXSearchHotItem({
    super.key,
    required this.item,
    required this.index,
    required this.onTap,
    required this.onFavorite,
    this.pending = false,
  });
  final MSXSearchItemUiData item;
  final int index;
  final VoidCallback onTap;
  final ValueChanged<bool> onFavorite;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final parts = item.symbol.split('_');
    final base = parts.first;
    // 热门第一行使用接口展示名，报价币仍沿用次级文字样式；兼容旧调用传入的 symbol。
    final display = item.marketName.isEmpty ? item.symbol : item.marketName;
    final title = display.contains('_')
        ? display.replaceAll('_', '/').toUpperCase()
        : display;
    final separator = title.lastIndexOf('/');
    final name = separator < 0 ? title : title.substring(0, separator);
    final quote = separator < 0 ? '' : title.substring(separator);
    final rate = item.ticker;
    final change = rate == null
        ? '--'
        : '${rate > 0 ? '+' : ''}${(rate * 100).toStringAsFixed(2)}%';
    // 收藏热区不会触发行导航；状态由请求完成后的父组件回显，加载时阻止重复提交。
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 60,
        child: Row(
          children: [
            // 固定序号列保持图标对齐；多位排名与大字体按需缩小，禁止拆成多行。
            SizedBox(
              width: 24,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '${index + 1}',
                  maxLines: 1,
                  softWrap: false,
                  style: (index < 3 ? colors.hot : colors.textThird).s14W500,
                ),
              ),
            ),
            const SizedBox(width: 8),
            MSXQuotaCoinIcon(logo: item.imgUrl, symbol: base, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: name, style: colors.textFirst.s14W500),
                        TextSpan(text: quote, style: colors.textSecond.s13W400),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  // 仅展示币种全称，缺失时不回退主标题，也不保留副标题占位。
                  if (item.desc?.trim().isNotEmpty ?? false)
                    Text(
                      item.desc!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: colors.textSecond.s12W400,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * .35),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    item.price,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: colors.textFirst.s14W500,
                  ),
                  Text(
                    change,
                    style: (rate == null || rate == 0
                            ? colors.textThird
                            : rate > 0
                                ? colors.positive
                                : colors.negative)
                        .s12W400,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            InkWell(
              key: ValueKey('search-favorite-${item.symbol}'),
              onTap: () {
                if (!pending) onFavorite(!item.isFavorites);
              },
              child: SizedBox(
                width: 20,
                height: 44,
                child: Center(
                  child: SvgPicture.asset(
                    item.isFavorites
                        ? 'assets/images/icon/search_default_fill.svg'
                        : 'assets/images/icon/search_default_star.svg',
                    width: 20,
                    height: 20,
                    colorFilter: ColorFilter.mode(
                      item.isFavorites ? colors.warning : colors.textSecond,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
