import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';

enum MSXCompare {
  small, //成交价比上次小
  big, //成交价比上次大
  custom, //显示普通字体颜色
}

/// 股票交易区域的美股顶部组件
class MSXStockTradeUsDepthTopWidget extends StatefulWidget {
  ///当前市场的24h涨跌幅
  final MSXTickerModel? stockTicker24h;

  //当前市场配置
  final MSXSpotMarketConfig? currentSymbolConfig;

  //最新价的点击事件
  final ValueChanged<String?> lastPriceOnclick;

  //点击价格的点击回调
  final ValueChanged<MSXDepthItemModel?> priceClickCallback;

  final List<MSXDepthItemModel>? askLists;

  final List<MSXDepthItemModel>? bidLists;

  const MSXStockTradeUsDepthTopWidget(
      {super.key,
      this.stockTicker24h,
      this.currentSymbolConfig,
      this.askLists,
      this.bidLists,
      required this.priceClickCallback,
      required this.lastPriceOnclick});

  @override
  State<StatefulWidget> createState() {
    return MSXStockTradeUsDepthTopWidgetState();
  }
}

class MSXStockTradeUsDepthTopWidgetState
    extends State<MSXStockTradeUsDepthTopWidget>
    with LifecycleAware, LifecycleMixin {
  //以下两个变量都是为了比较最新价的变动
  MSXStepLast? _stepLast;
  var type = MSXCompare.custom;
  //当前选择的是上面哪个
  int currentDepthChoose = 0;

  final double _otherLayoutHeight = 70;

  @override
  Widget build(BuildContext context) {
    return _getBody();
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    // if (event == LifecycleEvent.visible) {
    //   _getSpotDepthType();
    // }
  }

  Widget _getBody() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        _getPriceWidget(),
        _buildDepthWidget(),
      ],
    );
  }

  //买盘盘口
  Widget _buildBidDepth() {
    var count = 1;
    count = 1;

    var endIndex = count;
    if ((widget.bidLists?.length ?? 0) < count) {
      endIndex = widget.bidLists?.length ?? 0;
    }

    var endIndexAsk = count - 1;
    if ((widget.askLists?.length ?? 0) < count) {
      if ((widget.askLists?.length ?? 0) > 0) {
        endIndexAsk = (widget.askLists?.length ?? 0) - 1;
      } else {
        endIndexAsk = 0;
      }
    }

    var subList = widget.bidLists?.sublist(0, endIndex);

    // var maxTotalAmount = 0.0;
    // try {
    //   maxTotalAmount = max(
    //       widget.bidLists?[endIndex > 0 ? endIndex - 1 : 0].totalAmount
    //               ?.toDouble() ??
    //           0,
    //       widget.askLists?[endIndexAsk].totalAmount?.toDouble() ?? 0);
    // } catch (e) {}
    return ListView.builder(
        padding: const EdgeInsets.only(top: 0),
        itemCount: count,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (context, index) {
          var price = '--';
          var amount = '--';
          if (subList != null &&
              subList.isNotEmpty == true &&
              subList.length > index) {
            subList[index].price?.let((self) => price = self);
            subList[index].showAmount?.let((self) => amount = self);
            if (price.decimal <= Decimal.zero) {
              price = '--';
              amount = '--';
            }
          }
          return Container(
            decoration: BoxDecoration(
              color: context.cvColors().positiveA10,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        widget.priceClickCallback.call(subList?[index]);
                      },
                      splashColor: context.cvColors().splashColor,
                      highlightColor: context.cvColors().highlightColor,
                      borderRadius: BorderRadius.circular(4), // 可选：圆角
                      splashFactory: InkRipple.splashFactory, // 使用更快的水波纹
                      // 注意：InkRipple 比默认的 InkSplash 动画更快
                      child: SizedBox(
                        height: 36,
                        width: double.infinity,
                        child: Stack(
                          alignment: AlignmentDirectional.centerEnd,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 8, left: 8),
                              child: Row(
                                children: [
                                  AutoSizeText(
                                    context.l10n().flutter_buy_short,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    minFontSize: 1,
                                    style: context.cvColors().positive.s12W400,
                                    strutStyle: const StrutStyle(
                                      forceStrutHeight: true,
                                    ),
                                  ),
                                  const SizedBox(
                                    width: 4,
                                  ),
                                  AutoSizeText(
                                    price.toIndentString() ?? price,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.cvColors().positive.s12W400,
                                    strutStyle: const StrutStyle(
                                      forceStrutHeight: true,
                                    ),
                                  ),
                                  const Spacer(),
                                  AutoSizeText(
                                    amount.toIndentString() ?? amount,
                                    textAlign: TextAlign.end,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        context.cvColors().textFirst.s12W400,
                                    strutStyle: const StrutStyle(
                                      forceStrutHeight: true,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Positioned(
                            //   left: 0,
                            //   right: 0,
                            //   bottom: 0,
                            //   child: Container(
                            //     color: context.cvColors().positive,
                            //     height: 2,
                            //   ),
                            // ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        });
  }

  //最新价，涨跌幅
  Widget _getLastPriceWidget() {
    if (_stepLast == null ||
        _stepLast?.symbol != widget.stockTicker24h?.symbol) {
      _stepLast = null;
      type = MSXCompare.custom;
    } else {
      if ((widget.stockTicker24h?.close?.toDoubleOrNull() ?? 0) >
          (_stepLast?.stepLastPrice?.toDoubleOrNull() ?? 0)) {
        type = MSXCompare.big;
      } else if ((widget.stockTicker24h?.close?.toDoubleOrNull() ?? 0) <
          (_stepLast?.stepLastPrice?.toDoubleOrNull() ?? 0)) {
        type = MSXCompare.small;
      }
    }
    _stepLast = MSXStepLast(
        stepLastPrice: widget.stockTicker24h?.close,
        symbol: widget.stockTicker24h?.symbol);

    int pricePrecision = stocksDataController
            .getStockSymbol(widget.currentSymbolConfig?.symbol ?? '')
            ?.pricePrecision ??
        0;
    return InkWell(
      onTap: () {
        widget.lastPriceOnclick.call(widget.stockTicker24h?.close);
      },
      child: Container(
        alignment: Alignment.centerLeft,
        child: AutoSizeText(
            widget.stockTicker24h?.close?.toDecimalString(
                    minDigits: pricePrecision, scale: pricePrecision) ??
                '--',
            maxLines: 1,
            style: context.cvColors().textFirst.s18W700.copyWith(
                color: type == MSXCompare.small
                    ? context.cvColors().negative
                    : type == MSXCompare.big
                        ? context.cvColors().positive
                        : context.cvColors().textFirst)),
      ),
    );
  }

  /// 买盘卖盘
  Widget _buildDepthWidget() {
    return Container(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 6),
      decoration: BoxDecoration(
        // 这里可以保留 borderRadius，方便后续扩展其他装饰属性
        borderRadius: BorderRadius.circular(4),
      ),
      clipBehavior: Clip.hardEdge,
      child: Row(
        children: [
          Expanded(
              child: Container(
            child: _buildBidDepth(),
          )),
          Expanded(
              child: Container(
            child: _getSellDepth(),
          ))
        ],
      ),
    );
  }

  //卖盘盘口
  Widget _getSellDepth() {
    var count = 1;

    var endIndex = count;
    if ((widget.askLists?.length ?? 0) < count) {
      endIndex = widget.askLists?.length ?? 0;
    }

    var endIndexBid = count - 1;
    if ((widget.bidLists?.length ?? 0) < count) {
      if ((widget.bidLists?.length ?? 0) > 0) {
        endIndexBid = (widget.bidLists?.length ?? 0) - 1;
      } else {
        endIndexBid = 0;
      }
    }

    var subList = widget.askLists?.sublist(0, endIndex);
    return ListView.builder(
        padding: const EdgeInsets.only(top: 0),
        itemCount: count,
        reverse: true,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (context, index) {
          var price = '--';
          var amount = '--';
          if (subList != null &&
              subList.isNotEmpty == true &&
              subList.length > index) {
            subList[index].price?.let((self) => price = self);
            subList[index].showAmount?.let((self) => amount = self);
            if (price.decimal <= Decimal.zero) {
              price = '--';
              amount = '--';
            }
          }
          return Container(
            decoration: BoxDecoration(
              color: context.cvColors().negativeA10,
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(4),
                bottomRight: Radius.circular(4),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        widget.priceClickCallback.call(subList?[index]);
                      },
                      splashColor: context.cvColors().splashColor,
                      highlightColor: context.cvColors().highlightColor,
                      borderRadius: BorderRadius.circular(4), // 可选：圆角
                      splashFactory: InkRipple.splashFactory, // 使用更快的水波纹
                      child: SizedBox(
                        height: 36,
                        child: Stack(
                          // alignment: AlignmentDirectional.bottomEnd,
                          alignment: Alignment.center,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 8, left: 8),
                              child: Row(
                                children: [
                                  AutoSizeText(
                                    amount.toIndentString() ?? amount,
                                    textAlign: TextAlign.end,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        context.cvColors().textFirst.s12W400,
                                    strutStyle: const StrutStyle(
                                      forceStrutHeight: true,
                                    ),
                                  ),
                                  const Spacer(),
                                  AutoSizeText(
                                    context.l10n().flutter_sell_short,
                                    textAlign: TextAlign.end,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.cvColors().negative.s12W400,
                                    strutStyle: const StrutStyle(
                                      forceStrutHeight: true,
                                    ),
                                  ),
                                  const SizedBox(
                                    width: 4,
                                  ),
                                  AutoSizeText(
                                    price.toIndentString() ?? price,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    minFontSize: 1,
                                    style: context.cvColors().negative.s12W400,
                                    strutStyle: const StrutStyle(
                                      forceStrutHeight: true,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Positioned(
                            //   left: 0,
                            //   right: 0,
                            //   bottom: 0,
                            //   child: Container(
                            //     color: context.cvColors().negative,
                            //     height: 2,
                            //   ),
                            // ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        });
  }

  //价格，数量标题栏
  Widget _getPriceWidget() {
    // var showCrValue = stringToPercentValue(widget.stockTicker24h?.changeRate);
    // Color crColor =
    //     (Decimal.tryParse(widget.stockTicker24h?.changeRate ?? '') ??
    //                 Decimal.zero) <
    //             Decimal.zero
    //         ? context.cvColors().negative
    //         : context.cvColors().positive;
    return Container(
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: Row(
        children: [
          _getLastPriceWidget(),
          // const Spacer(),
          // Text(
          //   showCrValue, // ws不停的变动的
          //   style: crColor.s12W600,
          // )
        ],
      ),
    );
  }
}

//上一次最新的成交价，以及对应的市场
class MSXStepLast {
  String? stepLastPrice;
  String? symbol;

  MSXStepLast({this.stepLastPrice, this.symbol});
}
