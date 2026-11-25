import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_stocks/msx_controller/msx_fav_stock_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';

/// 搜索股票item展示
class MSXSearchStocksListItemWidget extends StatefulWidget {
  const MSXSearchStocksListItemWidget({
    super.key,
    required this.stocksMarketModel,
    this.showFavoriteIcon = false,
    this.saveItemToHistoryFunc,
    this.clickSymbolCallback,
  });

  final MSXStocksMarketModel stocksMarketModel;
  final Function(MSXSearchItemUiData)? saveItemToHistoryFunc;
  final ValueChanged<MSXStocksMarketModel>? clickSymbolCallback;
  final bool showFavoriteIcon;

  @override
  State<MSXSearchStocksListItemWidget> createState() =>
      MSX_SearchStocksListItemWidgetState();
}

class MSX_SearchStocksListItemWidgetState
    extends State<MSXSearchStocksListItemWidget> {
  @override
  Widget build(BuildContext context) {
    return _buildStockItem(widget.stocksMarketModel);
  }

  Widget _buildStockItem(MSXStocksMarketModel itemData) {
    MSXSpotMarketConfig? symbol = widget.stocksMarketModel.symbol;
    return InkWell(
      onTap: () => _stockOnTap(itemData),
      child: Container(
        height: 60,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Obx(() {
              final isFavorite = widget.stocksMarketModel.isFavorite.value;
              return _favoriteWidget(symbol, isFavorite);
            }),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildName(symbol),
                  _buildCodeMarket(symbol),
                ],
              ),
            ),
            Obx(() {
              MSXStocksTicker24h? ticker = widget.stocksMarketModel.ticker.value;
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _buildPrice(ticker),
                  _buildChangeRateButton(ticker),
                ],
              );
            },
            ),
          ],
        ),
      ),
    );
  }

  Widget _favoriteWidget(MSXSpotMarketConfig? symbol, bool isFavorite) {
    return Visibility(
      visible: widget.showFavoriteIcon,
      child: Row(
        children: [
          InkWell(
            onTap: () {
              favStockController.setOptional(context, symbol?.symbol ?? '', !isFavorite);
            },
            child: isFavorite
                ? SvgPicture.asset(
                    MsximageAsset.assetSvgMsxQuotaFavStarFill,
                    width: 16,
                    height: 16,
                  )
                : SvgPicture.asset(
                    MsximageAsset.assetSvgMsxQuotaFavStar,
                    fit: BoxFit.fill,
                    width: 16,
                    height: 16,
                    colorFilter: ColorFilter.mode(
                      context.cvColors().textDisable,
                      BlendMode.srcATop,
                    ),
                  ),
          ),
          const SizedBox(width: 13),
        ],
      ),
    );
  }

  /// 股票名称
  Widget _buildName(MSXSpotMarketConfig symbol) {
    final stockName = symbol.displayName?.split('/')[0] ?? '--';
    final quoteCurrency = symbol.quoteCurrency?.toUpperCase() ?? '';
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: kJCScreenUtil.screenWidth - 150,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  stockName,
                  style: context.cvColors().textFirst.s16W500,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '/$quoteCurrency',
                style: context.cvColors().textThird.s12W400,
                maxLines: 1,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 股票代码和美港股标识
  Widget _buildCodeMarket(MSXSpotMarketConfig symbol) {
    final codeMarket =
        '${symbol.baseCurrency?.toUpperCase() ?? ''}.${symbol.market?.toUpperCase()}';
    return Row(
      children: [
        Text(
          codeMarket,
          style: context.cvColors().textThird.s12W400,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  /// 价格
  Widget _buildPrice(MSXStocksTicker24h? ticker) {
    return Text(
      ticker?.close ?? '--',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.end,
      style: context.cvColors().textFirst.s16W500,
    );
  }

  /// 涨跌幅
  Widget _buildChangeRateButton(MSXStocksTicker24h? ticker) {
    String changeRate = ticker?.changeRate != null
        ? '${ticker?.changeRate?.contains('-') == true ? '' : '+'}${stringToPercentValue(ticker?.changeRate)}'
        : '--';

    final isNegative = changeRate.contains('-') == true;
    final color = isNegative ? context.cvColors().negative : context.cvColors().positive;

    return AutoSizeText(
      changeRate,
      minFontSize: 8,
      textAlign: TextAlign.center,
      style: color.s12W400,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  void _stockOnTap(MSXStocksMarketModel item) {
    FocusScope.of(context).requestFocus(FocusNode());

    if (widget.clickSymbolCallback != null) {
      widget.clickSymbolCallback?.call(item);
    } else {
      item.symbol.symbol?.let((self) => context.push(
            MSXRouterManifest.stockKLineMainPage(symbol: self),
          ));
    }

    // 本地存储回调
    widget.saveItemToHistoryFunc?.call(MSXSearchItemUiData(
      MSXKlineMarketType.stock,
      item.symbol.symbol ?? '',
      item.symbol.displayName ?? '',
      item.ticker.value?.close ?? '--',
      item.ticker.value?.changeRate?.toDouble(),
      '',
      item.isFavorite.value,
      false,
      false,
      0,
      '',
      '',
      '',
      '',
    ));
  }
}
