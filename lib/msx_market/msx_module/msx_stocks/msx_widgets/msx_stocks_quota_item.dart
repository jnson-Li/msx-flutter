import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_extension.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_quota/msx_dialog/msx_spot_item_select_dialog.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_percent_change.dart';
import 'package:msx/msx_stocks/msx_controller/msx_fav_stock_controller.dart';

import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';

class MSXStocksQuotaItem extends StatefulWidget {
  MSXStocksQuotaItem({
    super.key,
    required this.stocksMarketModel,
    this.showOptionIcon = true,
    this.isOptionPage = false,
    this.needLongPress = true,
    this.onOptionalChanged,
    this.clickSymbolCallback,
  });

  MSXStocksMarketModel stocksMarketModel;
  bool showOptionIcon;
  bool isOptionPage;
  bool needLongPress;
  VoidCallback? onOptionalChanged;
  final ValueChanged<MSXStocksMarketModel>? clickSymbolCallback;

  @override
  State<MSXStocksQuotaItem> createState() => MSX_JuStocksQuotaItemState();
}

class MSX_JuStocksQuotaItemState extends State<MSXStocksQuotaItem> {
  bool onLongPress = false;
  GlobalKey key = GlobalKey();

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return _itemBuilder(context);
  }

  Widget _itemBuilder(
    BuildContext context,
  ) {
    MSXSpotMarketConfig? symbol = widget.stocksMarketModel.symbol;
    return Material(
      key: key,
      color: context.cvColors().bgFirst,
      child: InkWell(
        onLongPress: () {
          _onLongPress(symbol);
        },
        onTap: () {
          _onTap(symbol);
        },
        splashColor: Colors.transparent,
        highlightColor: context.cvColors().bgSecond,
        child: Container(
          height: 80,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          color: onLongPress && widget.needLongPress
              ? context.cvColors().bgSecond
              : Colors.transparent,
          child: Obx(() {
            MSXStocksTicker24h? ticker = widget.stocksMarketModel.ticker.value;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.max,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildName(symbol),
                          _buildCodeMarket(symbol),
                        ],
                      ),
                      const SizedBox(width: 25),
                      Expanded(child: _buildPrice(ticker)),
                    ],
                  ),
                ),
                const SizedBox(width: 25),
                _buildChangeRateButton(ticker),
              ],
            );
          }),
        ),
      ),
    );
  }

  /// 长按
  void _onLongPress(MSXSpotMarketConfig? symbol) {
    final window = WidgetsBinding.instance.platformDispatcher.views.first;
    final double statusBarHeight =
        window.viewPadding.top / window.devicePixelRatio;
    if (!widget.needLongPress) return;
    setState(() {
      onLongPress = true;
    });
    showSpotItemSelectedDialog(
            context: context,
            isOptionalPage: false,  // 暂不设置置顶、编辑
            isAddOptional: !widget.stocksMarketModel.isFavorite.value,
            symbol: symbol?.symbol,
            top: (key.globalPaintBounds?.top ?? 65) - statusBarHeight - 40)
        .then((value) {
      if (value != null) {
        var valueAs = value['item'] as List<dynamic>;
        _dealItemClick(valueAs[1], symbol: valueAs[0], addFavorite: valueAs[2]);
      }
      setState(() {
        onLongPress = false;
      });
    });
  }

  /// 点击
  void _onTap(MSXSpotMarketConfig? symbol) {
    setState(() {
      onLongPress = false;
    });
    if (symbol == null) return;
    if (widget.clickSymbolCallback != null) {
      widget.clickSymbolCallback?.call(widget.stocksMarketModel);
    } else {
      symbol.symbol?.let((self) => context.push(
            MSXRouterManifest.stockKLineMainPage(symbol: self),
          ));
    }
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
            maxWidth: kJCScreenUtil.screenWidth - 220,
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
    final codeMarket = '${symbol.baseCurrency?.toUpperCase() ?? ''}.${symbol.market?.toUpperCase()}';
    return Row(
      children: [
        Obx(() {
          bool visible = widget.stocksMarketModel.isFavorite.value && widget.showOptionIcon;
          return Visibility(
            visible: visible,
            child: Container(
              padding: const EdgeInsets.only(right: 2, top: 1),
              child: SvgPicture.asset(
                MsximageAsset.assetSvgMsxQuotaFavStarFill,
                width: 12,
                height: 12,
              ),
            ),
          );
        }),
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
    return MSXPercentChangeTag(change: changeRate);

  }

  // 处理添加自选，置顶，删除自选，编辑自选的点击事件
  Future<void> _dealItemClick(int itemId,
      {required String symbol, bool addFavorite = true}) async {
    switch (itemId) {
      case 0:

        ///添加自选:如果用户未登录，添加到本地
        ///删除自选:如果用户未登录，删除本地
        await favStockController.setOptional(context, symbol, addFavorite);
        widget.onOptionalChanged?.call();
        break;
      case 1:
        favStockController.setSingleDataTop(symbol);
        break;
      case 2:

        ///删除自选，如果用户未登录，删除本地的记录
        await favStockController.setOptional(context, symbol, false);
        break;
      case 3:

        ///编辑自选，跳转到编辑页面
        context.push(MSXRouterManifest.editOptionalPage(index: 2));
        break;
    }
  }
}
