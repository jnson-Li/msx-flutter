import 'dart:math';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';

enum MSXCompare {
  small, //成交价比上次小
  big, //成交价比上次大
  custom, //显示普通字体颜色
}

/// 股票交易区域的右边盘口区域组件
class MSXStockTradeRightWidget extends StatefulWidget {
  final double height;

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

  const MSXStockTradeRightWidget({
    super.key,
    required this.height,
    this.stockTicker24h,
    this.currentSymbolConfig,
    this.askLists,
    this.bidLists,
    required this.priceClickCallback,
    required this.lastPriceOnclick,
  });

  @override
  State<StatefulWidget> createState() {
    return MSXStockTradeRightWidgetState();
  }
}

class MSXStockTradeRightWidgetState extends State<MSXStockTradeRightWidget>
    with LifecycleAware, LifecycleMixin {
  //以下两个变量都是为了比较最新价的变动
  MSXStepLast? _stepLast;
  var type = MSXCompare.custom;

  //当前选择的是上面哪个
  int currentDepthChoose = 0;

  final double _otherLayoutHeight = 70;

  // MSXDepthType _depthType = MSXDepthType.countBase;

  @override
  Widget build(BuildContext context) {
    return _getBody();
  }

  MSXDepthItemModel getTotalAmount(
      {required int index, required List<MSXDepthItemModel>? subList}) {
    String? amountTotal = '0';
    if (index != 0) {
      Decimal total = Decimal.fromInt(0);
      for (int i = 0; i <= index; i++) {
        total += Decimal.parse(subList?[i].amount?.doubleSubmit() ?? '0');
      }
      amountTotal = total.toString();
    } else {
      amountTotal = subList?[index].amount?.doubleSubmit();
    }
    var bean = subList?[index];
    var newBean = MSXDepthItemModel(
        price: bean?.price,
        amount: bean?.amount,
        showAmount: bean?.showAmount,
        progress: bean?.progress,
        hasOrder: bean?.hasOrder,
        totalAmount: amountTotal
            ?.toDecimalString(
                scale: widget.currentSymbolConfig?.baseCurrencyPrecision ?? 8,
                isNeedGroupSeparator: false,
                mode: MSXRoundingMode.floor)
            ?.doubleSubmit());
    return newBean;
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.visible) {
      // _getSpotDepthType();
    }
  }

  Widget _getBody() {
    return SizedBox(
      height: widget.height,
      child: Stack(
        alignment: AlignmentDirectional.center,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              _getTitle(),
              Column(
                children: [
                  _getSellDepth(),
                  // const Spacer(),
                  _getLastPriceWidget(),
                  // const Spacer(),
                  _getBuyDepth(),
                ],
              )
            ],
          ),
          //暂停交易
          Offstage(
            offstage: widget.currentSymbolConfig?.tradingEnabled != false,
            child: _getPauseTrade(),
          ),
        ],
      ),
    );
  }

  //买盘盘口
  Widget _getBuyDepth() {
    var countNum = ((widget.height - _otherLayoutHeight) / 2) ~/ 20;
    var count = currentDepthChoose == 0
        ? countNum
        : currentDepthChoose == 1
            ? 0
            : countNum * 2;

    if (widget.currentSymbolConfig?.stockMarketType == MSXStockMarketType.hk) {
      count = 5;
    } else {
      count = 1;
    }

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

    var maxTotalAmount = 0.0;
    try {
      maxTotalAmount = max(
          widget.bidLists?[endIndex > 0 ? endIndex - 1 : 0].totalAmount
                  ?.toDouble() ??
              0,
          widget.askLists?[endIndexAsk].totalAmount?.toDouble() ?? 0);
    } catch (e) {}
    return ListView.builder(
        padding: const EdgeInsets.only(top: 0),
        itemCount: count,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (context, index) {
          var price = '--';
          var amount = '--';
          var progress = 0.0;
          var hasOrder = false;
          if (subList != null &&
              subList.isNotEmpty == true &&
              subList.length > index) {
            subList[index].price?.let((self) => price = self);
            subList[index].showAmount?.let((self) => amount = self);
            if (price.decimal <= Decimal.zero) {
              price = '--';
              amount = '--';
            }
            try {
              progress = (subList[index].totalAmount?.toDouble() ?? 0) /
                  maxTotalAmount;
            } catch (e) {
              progress = 0;
            }
            subList[index].hasOrder?.let((self) => hasOrder = self);
          }
          return Row(
            children: [
              Visibility(
                  visible: hasOrder,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.cvColors().main,
                    ),
                  )),
              Expanded(
                child: Material(
                  color: context.cvColors().bgFirst,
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
                      // color: context.cvColors().bgFirst,
                      height: 20,
                      width: double.infinity,
                      child: Stack(
                        alignment: AlignmentDirectional.centerEnd,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 2, left: 2),
                            child: Row(
                              children: [
                                Expanded(
                                  child: AutoSizeText(
                                      price.toIndentString() ?? price,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      minFontSize: 1,
                                      style: context.font12().copyWith(
                                          color: context.cvColors().positive)),
                                ),
                                AutoSizeText(amount.toIndentString() ?? amount,
                                    textAlign: TextAlign.end,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    minFontSize: 1,
                                    style: context.font12().copyWith(
                                        color:
                                            context.cvColors().textSecond)),
                              ],
                            ),
                          ),
                          AnimatedFractionallySizedBox(
                            alignment: Alignment.center,
                            widthFactor: progress,
                            curve: Curves.easeInOut,
                            duration: const Duration(milliseconds: 500),
                            child: Container(
                              color: context.cvColors().positiveA10,
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        });
  }

  //最新价，折合价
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
        padding:
            const EdgeInsets.only(top: 8, left: MSXUIConstants.px_6, bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AutoSizeText(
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
            // const SizedBox(
            //   height: 2,
            // ),
            // AutoSizeText(
            //     '${widget.convertCoin ?? ''} ${widget.convertAmount?.toIndentString() ?? '--'}',
            //     maxLines: 1,
            //     style: context.cvColors().textSecond.s10W400),
          ],
        ),
      ),
    );
  }

  //暂停交易的ui组件
  Widget _getPauseTrade() {
    return Container(
      width: double.infinity,
      // height: key.globalPaintBounds?.height,
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          image: DecorationImage(
            fit: BoxFit.fill,
            image: AssetImage(context.asset(MsximageAsset.assetWebpMsxSpotDepthBg)),
          )),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            widget.currentSymbolConfig?.symbol
                    ?.replaceAll('_', '/')
                    .toUpperCase() ??
                '',
            style: context.font16().copyWith(height: 1),
          ),
          const SizedBox(
            height: 4,
          ),
          Text(
            context.l10n().pause_trade, //暂停交易
            style: context
                .font16()
                .copyWith(color: context.cvColors().textSecond),
          )
        ],
      ),
    );
  }

  //卖盘盘口
  Widget _getSellDepth() {
    var countNum = ((widget.height - _otherLayoutHeight) / 2) ~/ 20;
    var count = currentDepthChoose == 0
        ? countNum
        : currentDepthChoose == 1
            ? countNum * 2
            : 0;

    if (widget.currentSymbolConfig?.stockMarketType == MSXStockMarketType.hk) {
      count = 5;
    } else {
      count = 1;
    }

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
    var maxTotalAmount = 0.0;
    try {
      maxTotalAmount = max(
          widget.askLists?[endIndex > 0 ? endIndex - 1 : 0].totalAmount
                  ?.toDouble() ??
              0,
          widget.bidLists?[endIndexBid].totalAmount?.toDouble() ?? 0);
    } catch (e) {}
    return ListView.builder(
        padding: const EdgeInsets.only(top: 0),
        itemCount: count,
        reverse: true,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (context, index) {
          var price = '--';
          var amount = '--';
          var progress = 0.0;
          var hasOrder = false;
          if (subList != null &&
              subList.isNotEmpty == true &&
              subList.length > index) {
            subList[index].price?.let((self) => price = self);
            subList[index].showAmount?.let((self) => amount = self);
            if (price.decimal <= Decimal.zero) {
              price = '--';
              amount = '--';
            }
            try {
              progress = (subList[index].totalAmount?.toDouble() ?? 0) /
                  maxTotalAmount;
            } catch (e) {
              progress = 0;
            }
            subList[index].hasOrder?.let((self) => hasOrder = self);
          }
          return Row(
            children: [
              Visibility(
                  visible: hasOrder,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.cvColors().main,
                    ),
                  )),
              Expanded(
                child: Material(
                  color: context.cvColors().bgFirst,
                  child: InkWell(
                    onTap: () {
                      widget.priceClickCallback.call(subList?[index]);
                    },
                    splashColor: context.cvColors().splashColor,
                    highlightColor: context.cvColors().highlightColor,
                    borderRadius: BorderRadius.circular(4), // 可选：圆角
                    splashFactory: InkRipple.splashFactory, // 使用更快的水波纹
                    child: SizedBox(
                      height: 20,
                      child: Stack(
                        alignment: AlignmentDirectional.centerEnd,
                        // alignment: Alignment.centerRight,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 2, left: 2),
                            child: Row(
                              children: [
                                Expanded(
                                  child: AutoSizeText(
                                      price.toIndentString() ?? price,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      minFontSize: 1,
                                      style: context.font12().copyWith(
                                          color: context.cvColors().negative)),
                                ),
                                AutoSizeText(amount.toIndentString() ?? amount,
                                    textAlign: TextAlign.end,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    minFontSize: 1,
                                    style: context.font12().copyWith(
                                        color:
                                            context.cvColors().textSecond)),
                              ],
                            ),
                          ),
                          AnimatedFractionallySizedBox(
                            alignment: Alignment.center,
                            widthFactor: progress,
                            curve: Curves.easeInOut,
                            duration: const Duration(milliseconds: 500),
                            child: Container(
                              color: context.cvColors().negativeA10,
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        });
  }

  //价格，数量标题栏
  Widget _getTitle() {
    String baseCurrency = context.l10n().stock_unit_shares;
    String quoteCurrency = stocksDataController
            .getStockCurrency(widget.currentSymbolConfig?.quoteCurrency ?? '')
            ?.displayName ??
        '';
    return Container(
      padding:
          const EdgeInsets.only(left: MSXUIConstants.px_6, bottom: 10, right: 0),
      child: Row(
        children: [
          Text('${context.l10n().price}\n($quoteCurrency)',
              style: context.cvColors().textThird.s10W400),
          Expanded(
              child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${context.l10n().count}\n($baseCurrency)',
                  textAlign: TextAlign.end,
                  style: context.cvColors().textThird.s10W400),
            ],
          ))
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
