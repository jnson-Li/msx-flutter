import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_min_height.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_shimmer.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_ranking_list/msx_widget/msx_ranking_list_symbol_view.dart';
import 'package:msx/msx_home/msx_widget/msx_home_list_widget.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// 首页榜单行。RWA 和币币共用这一行的价格、涨跌幅和跳转，只是行情类型不同。
class MSXHomeRankingQuoteList extends StatelessWidget {
  const MSXHomeRankingQuoteList({
    super.key,
    required this.items,
    required this.fiatUnit,
    required this.klineType,
    required this.objId,
    required this.objText,
    this.isFutures = false,
    this.onLongPress,
  });

  final List<MSXHomeListWidgetModel>? items;
  final String fiatUnit;
  final MSXKlineMarketType klineType;
  final String objId;
  final String objText;
  final bool isFutures;
  final void Function(
    LongPressStartDetails details,
    MSXHomeListWidgetModel item,
  )? onLongPress;

  @override
  Widget build(BuildContext context) {
    final rows = items;
    if (rows == null) {
      return MSXRankingListShimmer();
    }
    if (rows.isEmpty) {
      // 一条都没有时，空态区域仍按 6 行高度留白，「查看更多」在下面。
      return SizedBox(
        height: msxRankingRowHeight * msxRankingMinVisibleRows,
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Text(context.l10n().no_data),
          ),
        ),
      );
    }
    return Column(
      children: [
        for (final item in rows)
          MSXRankingListSymbolView(
            symbolName: _symbolName(item),
            closePrice: item.price ?? '--',
            convertPrice: _convertPrice(item),
            baseCode: item.baseCurrency,
            quoteName: _quoteName(item),
            logo: item.logo,
            pricePrecision: item.pricePrecision,
            change: double.tryParse(item.rate ?? ''),
            isSpot: !isFutures,
            typeName: isFutures ? context.l10n().futures_perpetual : null,
            objId: objId,
            objText: objText,
            coinType: item.symbol ?? '',
            onLongPressStart: onLongPress == null
                ? null
                : (details) => onLongPress!(details, item),
            onTap: () {
              context.push(
                MSXRouterManifest.kLineMainPage(
                  type: klineType,
                  symbol: item.symbol ?? '',
                  initPrice: item.price,
                ),
              );
            },
          ),
        msxRankingListGapBox(rows.length),
      ],
    );
  }

  /// 币币名称走币种配置，RWA 用行情行里的展示名，配置里没有时回退币种代码。
  String _symbolName(MSXHomeListWidgetModel item) {
    if (isFutures) {
      return item.symbol?.replaceFirst('_', '').toUpperCase() ??
          '${item.baseCurrency?.toUpperCase() ?? ''}${item.quoteCurrency?.toUpperCase() ?? ''}';
    }
    final config = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: item.baseCurrency ?? '');
    return item.baseDisplayName ??
        config?.displayName ??
        item.baseCurrency?.toUpperCase() ??
        '';
  }

  String _quoteName(MSXHomeListWidgetModel item) {
    if (isFutures) {
      return item.quoteCurrency?.toUpperCase() ?? '';
    }
    final config = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: item.quoteCurrency ?? '');
    return item.quoteDisplayName ??
        config?.displayName ??
        item.quoteCurrency?.toUpperCase() ??
        '';
  }

  String _convertPrice(MSXHomeListWidgetModel item) {
    final convert = MSXAssistPriceRepository().calculateConvertPriceSting(
      coin: item.quoteCurrency ?? '',
      amount: item.price ?? '0',
      fiat: MSXConvertRepository().currency,
    );
    if (convert == null) {
      return '--';
    }
    return '$fiatUnit$convert';
  }
}
