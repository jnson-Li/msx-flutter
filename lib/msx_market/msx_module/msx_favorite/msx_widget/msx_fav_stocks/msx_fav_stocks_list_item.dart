import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_quota/msx_dialog/msx_spot_item_select_dialog.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_percent_change.dart';
import 'package:msx/msx_stocks/msx_controller/msx_fav_stock_controller.dart';

import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';

class MSXFavStocksListItem extends StatefulWidget {
  MSXFavStocksListItem({
    required this.data,
    required this.index,
  });

  final int index;
  final MSXStocksMarketModel data;

  @override
  State<MSXFavStocksListItem> createState() => MSX_FavStocksListItemState();
}

class MSX_FavStocksListItemState extends State<MSXFavStocksListItem> {
  bool onLongPress = false;
  late MSXFavStockController optionLogic;

  @override
  void initState() {
    optionLogic = favStockController;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return _itemBuilder(context);
  }

  Widget _itemBuilder(BuildContext context) {
    MSXSpotMarketConfig? symbol = widget.data.symbol;
    return Material(
      color: context.cvColors().bgFirst,
      child: InkWell(
        onLongPress: longPress,
        onTap: () => _onTap(symbol),
        splashColor: Colors.transparent,
        highlightColor: context.cvColors().bgSecond,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          color:
              onLongPress ? context.cvColors().bgSecond : Colors.transparent,
          child: Obx(() {
            MSXStocksTicker24h? ticker = widget.data.ticker.value;
            return Row(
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

  /// 币种名称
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
    final codeMarket =
        '${symbol.baseCurrency?.toUpperCase() ?? ''}.${symbol.market?.toUpperCase()}';
    return Text(
      codeMarket,
      style: context.cvColors().textThird.s12W400,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  /// 最新价格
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

  /// 长按手势
  void longPress() {
    setState(() {
      onLongPress = true;
    });
    showSpotItemSelectedDialog(
            context: context,
            isOptionalPage: false,
            isAddOptional: !widget.data.isFavorite.value,
            symbol: widget.data.symbol.symbol,
            top: getBoundsFromGlobalPosition(context).top - 40)
        .then((value) {
      if (value != null) {
        var valueAs = value['item'] as List<dynamic>;
        _dealItemClick(
          valueAs[1],
          symbol: valueAs[0],
          addFavorite: valueAs[2],
        );
      }
      setState(() {
        onLongPress = false;
      });
    });
  }

  /// 点击事件
  void _onTap(MSXSpotMarketConfig? symbol) {
    setState(() {
      onLongPress = false;
    });
    symbol?.symbol?.let((self) => context.push(
          MSXRouterManifest.stockKLineMainPage(symbol: self),
        ));
  }

  /// 长按获取位置
  Rect getBoundsFromGlobalPosition(BuildContext context) {
    final window = WidgetsBinding.instance.platformDispatcher.views.first;
    final double statusBarHeight =
        window.viewPadding.top / window.devicePixelRatio;
    final RenderBox box = context.findRenderObject() as RenderBox;
    final Offset topLeft =
        box.localToGlobal(Offset.zero).translate(0, -statusBarHeight);
    final Size size = box.size;
    return topLeft & size;
  }

  // 处理添加自选，置顶，删除自选，编辑自选的点击事件
  Future<void> _dealItemClick(
    int itemId, {
    required String symbol,
    bool addFavorite = true,
  }) async {
    switch (itemId) {
      case 0:

        ///添加自选:如果用户未登录，添加到本地
        ///删除自选:如果用户未登录，删除本地
        optionLogic.setOptional(context, symbol, addFavorite);
        break;
      case 1:
        optionLogic.setSingleDataTop(symbol);
        break;
      case 2:

        ///删除自选，如果用户未登录，删除本地的记录
        await optionLogic.setOptional(context, symbol, false);
        break;
      case 3:

        ///编辑自选，跳转到编辑页面
        context.push(MSXRouterManifest.editOptionalPage(index: 2));
        break;
    }
  }
}
