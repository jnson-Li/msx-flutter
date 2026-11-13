import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_detail_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_quote_model.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_k_line/msx_widget/msx_favorite_button.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_quote_controller.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_watch_controller.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_ticker_bar.dart';

/// 文章详情关联标的列表：名称 / 代码、最新价、涨跌幅（盘前标记）、自选星标
///
/// 每次进入详情都完整展示全部标的，不折叠；
/// 价格与星标分别监听行情、自选状态，推送或切换只刷新对应行。
class MSXNewsPointRelatedSymbols extends StatelessWidget {
  final List<MSXNewsPointRelatedSymbol> symbols;
  final MSXNewsPointQuoteController quoteController;
  final MSXNewsPointWatchController watchController;
  final ValueChanged<MSXNewsPointRelatedSymbol> onSymbolTap;
  final ValueChanged<MSXNewsPointRelatedSymbol> onWatchTap;

  const MSXNewsPointRelatedSymbols({
    super.key,
    required this.symbols,
    required this.quoteController,
    required this.watchController,
    required this.onSymbolTap,
    required this.onWatchTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Column(
      children: [
        for (var i = 0; i < symbols.length; i++) ...[
          if (i > 0)
            Divider(height: 0.5, thickness: 0.5, color: colors.borderSubtle),
          _SymbolRow(
            symbol: symbols[i],
            quoteController: quoteController,
            watchController: watchController,
            onTap: () => onSymbolTap(symbols[i]),
            onWatchTap: () => onWatchTap(symbols[i]),
          ),
        ],
      ],
    );
  }
}

/// 单行标的：左侧名称与代码，右侧价格、涨跌幅（固定宽度右对齐，避免星标错位）与星标
/// 设计稿尺寸：行高不低于 48、上下 6，各列间距 8，涨跌幅列宽 100，星标 16
///
/// 全部类型优先展示 coin-data 轮询行情，未返回前展示接口快照；仅美股现货显示自选星标。
class _SymbolRow extends StatelessWidget {
  final MSXNewsPointRelatedSymbol symbol;
  final MSXNewsPointQuoteController quoteController;
  final MSXNewsPointWatchController watchController;
  final VoidCallback onTap;
  final VoidCallback onWatchTap;

  const _SymbolRow({
    required this.symbol,
    required this.quoteController,
    required this.watchController,
    required this.onTap,
    required this.onWatchTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      symbol.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textFirst,
                        fontSize: 12,
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      msxNewsPointDisplaySymbol(symbol.symbol),
                      style: TextStyle(
                        color: colors.textSecond,
                        fontSize: 10,
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              // 行情：全部类型都读取 coin-data 轮询结果，未返回前回退文章接口快照
              Obx(() => _quoteView(context,
                  quoteController.quotes[symbol.quoteKey] ?? symbol.snapshot)),
              // 自选星标：全部类型都支持自选，各自分发到对应的市场自选仓库。
              // 收藏状态按 (symbol + coinType) 判断，避免同名不同类型互相污染
              // （如 BTC 现货 vs BTC 合约）。
              const SizedBox(width: 8),
              Obx(() => MSXFavoriteButton(
                    isFavorite: watchController.isWatched(
                        symbol.symbol, symbol.coinType),
                    imageWithHeight: 16,
                    margin: EdgeInsets.zero,
                    onTap: onWatchTap,
                  )),
            ],
          ),
        ),
      ),
    );
  }

  /// 行情区域（右侧两列：价格列、涨跌幅列固定宽 100 右对齐）
  ///
  /// - 第一行：常规时段价格与涨跌幅，同色跟随用户涨跌色设置，缺失时为 `--`；
  /// - 第二行：仅盘前 / 盘后展示，灰色小字显示扩展时段实时价格、涨跌幅与时段标签。
  Widget _quoteView(BuildContext context, MSXNewsPointQuote? quote) {
    final colors = context.cvColors();
    final color =
        msxNewsPointTrendColor(context, quote?.trend ?? MSXNewsPointTrend.flat);
    final mainStyle = TextStyle(
      color: color,
      fontSize: 12,
      height: 1.3,
      fontWeight: FontWeight.w500,
    );
    final subStyle = TextStyle(
      color: colors.textSecond,
      fontSize: 10,
      height: 1.3,
      fontWeight: FontWeight.w500,
    );
    final sessionLabel = _sessionLabel(context, quote);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 价格列：常规价格，扩展时段下方为扩展价格
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(quote?.priceText ?? '--', style: mainStyle),
            if (sessionLabel != null)
              Text(quote!.extendedPriceText, style: subStyle),
          ],
        ),
        const SizedBox(width: 8),
        // 涨跌幅列：常规涨跌幅，扩展时段下方为「扩展涨跌幅 (盘前/盘后)」，过长时整体缩小不换行
        SizedBox(
          width: 100,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(quote?.changeRateText ?? '--', style: mainStyle),
              if (sessionLabel != null)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${quote!.extendedChangeRateText} $sessionLabel',
                    style: subStyle,
                    maxLines: 1,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// 扩展时段标签：盘前「(盘前)」、盘后「(盘后)」，其他时段返回 null 不展示第二行
  String? _sessionLabel(BuildContext context, MSXNewsPointQuote? quote) {
    if (quote == null) return null;
    if (quote.isPreMarket) return context.l10n().news_point_pre_market;
    if (quote.isAfterHours) return context.l10n().news_point_after_hours;
    return null;
  }
}
