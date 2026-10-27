import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_order_controller.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXJCFuturesTradeBookCellWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesTradeBookCellWidget({
    super.key,
    required this.coinType,
    required this.formWidth,
    required this.listShowCount,
    required this.isSell,
    required this.depthList,
    required this.depthChoose,
    required this.isShowForbid,
    required this.isShowValidCoupons,
  });

  /// 盘口的宽度
  final double formWidth;

  /// 盘口数量
  final int listShowCount;

  /// 是否是卖盘
  final bool isSell;

  ///
  final List<MSXDepthItemModel> depthList;

  ///
  final MSXJCDepthChooseType depthChoose;

  /// 是否显示禁止开仓提示
  final bool isShowForbid;

  /// 是否显示可用体验金券
  final bool isShowValidCoupons;

  /// 所属市场由入口传入，独立 RWA 页面不依赖普通合约页面祖先。
  final MSXKlineMarketType coinType;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXJCFuturesTradeBookCellWidgetState();
  }
}

class MSXJCFuturesTradeBookCellWidgetState extends ConsumerState<MSXJCFuturesTradeBookCellWidget> {
  ///
  final GlobalKey globalKey = GlobalKey();

  /// 默认限单价
  late MSXFuturesOrderType _orderType = MSXFuturesOrderType.LIMIT;

  ///
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  @override
  void initState() {
    super.initState();
  }

  int get _listShowCount {
    return widget.listShowCount;
    // return MSXJCFuturesMath(coinType: _coinType).getOrderbookShowCount(
    //   isShowForbid: widget.isShowForbid,
    //   isShowValidCoupons: widget.isShowValidCoupons,
    //   depthChoose: widget.depthChoose,
    // );
    //   var countNum = ((widget.formHeight - _otherLayoutHeight) / 2) ~/ 20;
    // var count = currentDepthChoose == 0
    //     ? countNum
    //     : currentDepthChoose == 1
    //         ? countNum * 2
    //         : 0;

    // var endIndex = count;
    // if ((widget.askLists?.length ?? 0) < count) {
    //   endIndex = widget.askLists?.length ?? 0;
    // }

    // var endIndexBid = count - 1;
    // if ((widget.bidLists?.length ?? 0) < count) {
    //   if ((widget.bidLists?.length ?? 0) > 0) {
    //     endIndexBid = (widget.bidLists?.length ?? 0) - 1;
    //   } else {
    //     endIndexBid = 0;
    //   }
    // }

    // var subList = widget.askLists?.sublist(0, endIndex);
    // var maxTotalAmount = 0.0;
    // try {
    //   maxTotalAmount = max(
    //       widget.askLists?[endIndex > 0 ? endIndex - 1 : 0].totalAmount
    //               ?.toDouble() ??
    //           0,
    //       widget.bidLists?[endIndexBid].totalAmount?.toDouble() ?? 0);
    // } catch (e) {}
  }

  MSXDepthItemModel? _getDepthM(int index) {
    if (index < 0) {
      return null;
    }
    final list = widget.depthList;
    var endIndex = _listShowCount;
    if (list.length < _listShowCount) {
      endIndex = list.length;
    }
    var subList = list.sublist(0, endIndex);
    if (subList.isEmpty) {
      return null;
    }
    if (index >= subList.length) {
      return null;
    }
    return subList[index];
  }

  @override
  Widget build(BuildContext context) {
    _orderType = ref.read(futuresStateProvider(type: _coinType).select((value) => value.orderType));
    return _getTradeBookCellWidget();
  }

  Widget _getTradeBookCellWidget() {
    Color bgColor;
    if (widget.isSell) {
      bgColor = context.cvColors().tradeSell.withValues(alpha: 0.1);
    } else {
      bgColor = context.cvColors().tradeBuy.withValues(alpha: 0.1);
    }
    // 字体颜色
    Color leftTextColor;
    if (widget.isSell) {
      leftTextColor = context.cvColors().tradeSell;
    } else {
      leftTextColor = context.cvColors().tradeBuy;
    }
    // double cellHeight = widget.formHeight / _listShowCount;
    double cellHeight = 20.0;

    return Container(
      height: _listShowCount * cellHeight,
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
      ),
      child: ListView.builder(
          padding: const EdgeInsets.only(top: 0),
          itemCount: _listShowCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemBuilder: (context, index) {
            MSXDepthItemModel? depthItemModel;
            if (widget.isSell) {
              /// 卖盘是从底部加载的，上面的
              depthItemModel = _getDepthM(_listShowCount - index - 1);
            } else {
              /// 下面的
              depthItemModel = _getDepthM(index);
            }
            double progress = depthItemModel?.progress ?? 0;
            if (progress > 1) {
              progress = 1;
            } else if (progress < 0) {
              progress = 0;
            }
            return Material(
              color: context.cvColors().bgFirst,
              child: InkWell(
                onTap: () {
                  final price = depthItemModel?.price;
                  if (price != null) {
                    ref
                        .read(futuresStateProvider(type: _coinType).notifier)
                        .updatePriceInputFillValue(price, true);
                  }
                  Decimal amountDecimal = 0.decimal;
                  if (widget.isSell) {
                    // 上面的 卖盘
                    for (var i = index; i < _listShowCount; i++) {
                      MSXDepthItemModel? model = _getDepthM(_listShowCount - i - 1);
                      amountDecimal += (model?.amountDecimal?.decimal ?? 0.decimal);
                    }
                  } else {
                    // 下面的 买盘
                    for (var i = 0; i <= index; i++) {
                      MSXDepthItemModel? model = _getDepthM(i);
                      amountDecimal += (model?.amountDecimal?.decimal ?? 0.decimal);
                    }
                  }
                  if (amountDecimal != 0.decimal) {
                    final symbolStr =
                        ref.read(futuresStateProvider(type: _coinType)).symbolM.symbol;
                    MSXEventsTrackUtil.track(futuresDepthClick, properties: {
                      'price': price,
                      'side': widget.isSell ? 'short' : 'long',
                      'contract_type': MSXKlineMarketType.uType.eventTrackType,
                      'symbol': symbolStr
                    });
                    eventBus.fire(MSXJCFuturesFillValue(
                        isSell: widget.isSell, amountDecimal: amountDecimal, priceValue: price));
                  }
                },
                splashColor: context.cvColors().splashColor,
                highlightColor: context.cvColors().highlightColor,
                borderRadius: BorderRadius.circular(4), // 可选：圆角
                // onTap: () {
                // },
                child: SizedBox(
                  // clipBehavior: Clip.none,
                  // color: context.cvColors().bgFirst,
                  height: cellHeight,
                  child: Stack(
                    alignment: AlignmentDirectional.centerEnd,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 2),
                        child: Row(
                          children: [
                            Text(depthItemModel?.price ?? "--", style: leftTextColor.s12W400),
                            Expanded(
                                child: Text(depthItemModel?.showAmount ?? "--",
                                    textAlign: TextAlign.end,
                                    style: context.cvColors().textFirst.s12W400)),
                          ],
                        ),
                      ),
                      AnimatedFractionallySizedBox(
                        alignment: Alignment.center,
                        widthFactor: progress,
                        curve: Curves.easeInOut,
                        duration: const Duration(milliseconds: 500),
                        child: Container(
                          color: bgColor,
                        ),
                      )
                    ],
                  ),
                ),
              ),
            );
          }),
    );
  }
}
