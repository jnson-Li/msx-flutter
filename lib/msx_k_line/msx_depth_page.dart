import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_unit_helper.dart';
import 'package:msx/main.dart';

import 'package:flutter_popup/flutter_popup.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_prefs.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_depth_type_dialog.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXDepthItemWidgetModel {
  int index;

  /// 买
  MSXDepthItemModel? bid;

  /// 卖
  MSXDepthItemModel? ask;

  MSXDepthItemWidgetModel({required this.index, this.bid, this.ask,});
}

class MSXDepthItemModel {
  /// 价格
  String? price;

  /// 数量
  String? amount;

  ///显示数量 数值过大，后面带KMB,
  String? showAmount;

  /// 0-index 的委托总量
  String? totalAmount;

  ///显示数量 数值过大，后面带KMB,
  String? showTotalAmount;

  /// 数量（计价币种）
  String? amountInQuote;

  /// 数量（计价币种）,数值过大，后面带KMB,
  String? showAmountInQuote;

  /// 0-index 数量（计价币种）
  String? totalAmountInQuote;

  /// 0-index 数量（计价币种）,数值过大，后面带KMB,
  String? showTotalAmountInQuote;

  /// 比例
  double? progress;

  /// 是否有委托单
  bool? hasOrder;

  /// amount.toDecimalString
  String? amountDecimal;

  MSXDepthItemModel(
      {this.price,
      this.amount,
      this.showAmount,
      this.progress,
      this.hasOrder,
      this.totalAmount,
      this.showTotalAmount,
      this.amountInQuote,
      this.showAmountInQuote,
      this.totalAmountInQuote,
      this.showTotalAmountInQuote,
      this.amountDecimal});
}

class MSXDepthPage extends StatefulWidget {
  MSXDepthPage(
      {super.key,
      required this.marketType,
      required this.quote,
      required this.base,
      this.datas,
      this.symbolModel, this.precisionWidget,});

  final MSXKlineMarketType marketType;

  final String quote;
  final String base;
  final List<MSXDepthItemWidgetModel>? datas;

  MSXFuturesSymbolModel? symbolModel;

  /// 订单精度
  final Widget? precisionWidget;

  @override
  State<MSXDepthPage> createState() => MSX_DepthPageState();
}

class MSX_DepthPageState extends State<MSXDepthPage> {
  MSXDepthType _depthType = MSXDepthType.countBase;
  MSXUnitType? unitType;

  int precision = 4;

  final mGroupingSeparator = MSXAppInfoManager().groupSeparator();
  final mDecimalSeparator = MSXAppInfoManager().decimalSeparator();

  @override
  void initState() {
    super.initState();
    if (widget.marketType == MSXKlineMarketType.spot ||
        widget.marketType == MSXKlineMarketType.margin) {
      MSXSpotTradePrefs.getSpotDepthType().then((value) {
        setState(() {
          _depthType = value;
        });
      });

    } else if (widget.marketType == MSXKlineMarketType.uType ||
        widget.marketType == MSXKlineMarketType.simUType) {
      unitType = kGlobalRef.read(futuresStateProvider(type: widget.marketType)).unitType;

      precision = MSXUnitHelper.contUnitPrecision(
          unitType!,
          futuresType: widget.marketType.futuresType ?? MSXFuturesType.uFuturesPerpetual,
          config: widget.symbolModel!);
    }

  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          _depthProportionWidget(context),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Stack(
              alignment: Alignment.center,
              children: [
                widget.marketType == MSXKlineMarketType.spot ||
                        widget.marketType == MSXKlineMarketType.margin
                    ? Positioned(
                        left: 0,
                        child: InkWell(
                          onTap: () {
                            showDepthTypeDialog(context,
                                    baseCurrency: widget.base,
                                    quoteCurrency: widget.quote,
                                    initDepthType: _depthType)
                                .then((value) {
                               if (value != null) {
                                        setState(() {
                                _depthType = value;
                              });
                              MSXSpotTradePrefs.setSpotDepthType(depthType: value);
                                  }
                            });
                          },
                          child: Row(
                            children: [
                              Text(
                                depthTypeToString(context, false,
                                    depthType: _depthType,
                                    baseCurrency: widget.base,
                                    quoteCurrency: widget.quote),
                                style: context.cvColors().textSecond.s10W400,
                              ),
                              const SizedBox(
                                width: 6,
                              ),
                              SvgPicture.asset(
                                context.asset(
                                    MsximageAsset.assetSvgMsxSpotArrowDropDown),
                                width: 8,
                                height: 4,
                                colorFilter: ColorFilter.mode(
                                    context.cvColors().textSecond,
                                    BlendMode.srcATop),
                              )
                            ],
                          ),
                        ),
                      )
                    : Positioned(
                        left: 0,
                        child: Text(
                          widget.marketType == MSXKlineMarketType.stock ? context.l10n().stock_kline_amount : context.l10n().k_line_depth_buy,
                          style: context.cvColors().textSecond.s10W400,
                        ),
                      ),
                Positioned(
                  child: widget.precisionWidget ?? Text(
                    context.l10n().price_with_unit.format([widget.quote]),
                    style: context.cvColors().textSecond.s10W400,
                  ),
                ),
                widget.marketType == MSXKlineMarketType.spot ||
                        widget.marketType == MSXKlineMarketType.margin
                    ? Positioned(
                        right: 0,
                        child: InkWell(
                          onTap: () {
                            showDepthTypeDialog(context,
                                    baseCurrency: widget.base,
                                    quoteCurrency: widget.quote,
                                    initDepthType: _depthType)
                                .then((value) {
                                  if (value != null) {
                                        setState(() {
                                _depthType = value;
                              });
                              MSXSpotTradePrefs.setSpotDepthType(depthType: value);
                                  }

                            });
                          },
                          child: Row(
                            children: [
                              Text(
                                depthTypeToString(context, false,
                                    depthType: _depthType,
                                    baseCurrency: widget.base,
                                    quoteCurrency: widget.quote),
                                style: context.cvColors().textSecond.s10W400,
                              ),
                              const SizedBox(
                                width: 6,
                              ),
                              SvgPicture.asset(
                                context.asset(
                                    MsximageAsset.assetSvgMsxSpotArrowDropDown, noDark: true),
                                width: 8,
                                height: 4,
                                colorFilter: ColorFilter.mode(
                                    context.cvColors().textSecond,
                                    BlendMode.srcATop),
                              )
                            ],
                          ),
                        ),
                      )
                    : Positioned(
                        right: 0,
                        child: Text(
                          widget.marketType == MSXKlineMarketType.stock ? context.l10n().stock_kline_amount : context.l10n().k_line_depth_sell,
                          style: context.cvColors().textSecond.s10W400,
                        ),
                      ),
              ],
            ),
          ),
          AnimatedList(
            physics: NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            initialItemCount: 30,
            itemBuilder: _itemBuilder,
          ),
        ],
      ),
    );
  }

  /// 买卖占比（仅合约）
  Widget _depthProportionWidget(BuildContext context) {
    final data = widget.datas;
    if (data != null && !widget.marketType.isSpot) {
      final front = data.take(20).toList();
      double bidAmount = 0;
      double askAmount = 0;
      for (var item in front) {
        bidAmount += item.bid?.amount?.toDouble() ?? 0;
        askAmount += item.ask?.amount?.toDouble() ?? 0;
      }
      double bidRate = 0;
      double askRate = 0;
      if (bidAmount + askAmount != 0) {
        bidRate = bidAmount / (bidAmount + askAmount);
        askRate = 1 - bidRate;
      } else {
        return Container(height: 5);
      }
      // '跟踪合约单簿前20档数据，实时更新数据为您提供下单参考。'
      return CustomPopup(
        arrowColor: context.cvColors().blackWhite,
        backgroundColor: context.cvColors().blackWhite,
        barrierColor: Colors.transparent,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        contentRadius: 5,
        content: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                context.l10n().depth_proportion_tip,
                style:
                    context.h4().copyWith(color: context.cvColors().whiteBlack),
              ),
            ),
            InkWell(
              onTap: () {
                context.popHybrid();
              },
              child: Padding(
                padding: const EdgeInsets.only(left: 5, top: 2),
                child: SvgPicture.asset(
                  MsximageAsset.assetSvgMsxHomeClose,
                  width: 12,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().whiteBlack, BlendMode.srcATop),
                ),
              ),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  numToPercentValue(bidRate),
                  style:
                      context.h5().copyWith(color: context.cvColors().positive),
                ),
              ),
              Expanded(
                flex: (bidRate * 100).toInt(),
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.cvColors().positive,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(4),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                flex: (askRate * 100).toInt(),
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.cvColors().negative,
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(4),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(
                  numToPercentValue(askRate),
                  style:
                      context.h5().copyWith(color: context.cvColors().negative),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      return Container(height: 5);
    }
  }

  Widget _itemBuilder(BuildContext context, int index, Animation<double> animation) {
    final data = widget.datas;
    if (data == null) {
      return Container(
        height: 25,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                      alignment: Alignment.center,
                      child: Text('-------', style: context.cvColors().textThird.s12W400)
                          .intoShimmer(context)),
                  Container(
                    alignment: Alignment.center,
                    child: Text('-----',
                            style: context.cvColors().positive.s12W400)
                        .intoShimmer(context),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    alignment: Alignment.center,
                    child: Text('-----',
                            style: context.cvColors().negative.s12W400)
                        .intoShimmer(context),
                  ),
                  Container(
                      alignment: Alignment.center,
                      child: Text('-------', style: context.cvColors().textThird.s12W400)
                          .intoShimmer(context)),
                ],
              ),
            ),
          ],
        ),
      );
    } else {
      MSXDepthItemModel? bid;
      MSXDepthItemModel? ask;
      MSXDepthItemWidgetModel? item;
      if (index < data.length) {
        item = data[index];
        bid = item.bid;
        ask = item.ask;
      }
      String? bidAmount;
      String? askAmount;
      if (widget.marketType == MSXKlineMarketType.spot ||
          widget.marketType == MSXKlineMarketType.margin) {
        switch (_depthType) {
          case MSXDepthType.countBase:
            bid?.showAmount?.let((self) => bidAmount = self);
            ask?.showAmount?.let((self) => askAmount = self);
            break;
          case MSXDepthType.accumulateBase:
            bid?.showTotalAmount?.let((self) => bidAmount = self);
            ask?.showTotalAmount?.let((self) => askAmount = self);
            break;
          case MSXDepthType.countQuote:
            bid?.showAmountInQuote?.let((self) => bidAmount = self);
            ask?.showAmountInQuote?.let((self) => askAmount = self);
            break;
          case MSXDepthType.accumulateQuote:
            bid?.showTotalAmountInQuote?.let((self) => bidAmount = self);
            ask?.showTotalAmountInQuote?.let((self) => askAmount = self);
            break;
        }
      } else if (widget.marketType == MSXKlineMarketType.uType || widget.marketType == MSXKlineMarketType.simUType) {
        final int bidZhang = bid?.amount
            ?.reverseFormat(
            mGroupingSeparator: mGroupingSeparator,
            mDecimalSeparator: mDecimalSeparator)
            ?.toInt() ??
            0;

        String currentPrice = MSXFuturesDataCenter.getMathPrice(coinType: widget.marketType, symbol: widget.symbolModel?.symbol ?? '');
        bidAmount = MSXUnitHelper.contToUnit(unitType!,
            contNum: bidZhang ,
            price: double.tryParse(currentPrice) ?? 0,
            futuresSize: widget.symbolModel?.contractSize ?? 0,
            futuresType: widget.marketType.futuresType ?? MSXFuturesType.uFuturesPerpetual).toAbbreviationString(scale: precision);

        final int askZhang = ask?.amount
            ?.reverseFormat(
            mGroupingSeparator: mGroupingSeparator,
            mDecimalSeparator: mDecimalSeparator)
            ?.toInt() ??
            0;
        askAmount = MSXUnitHelper.contToUnit(unitType!,
            contNum: askZhang,
            price: double.tryParse(currentPrice) ?? 0,
            futuresSize: widget.symbolModel?.contractSize ?? 0,
            futuresType: widget.marketType.futuresType ?? MSXFuturesType.uFuturesPerpetual).toAbbreviationString(scale: precision);
      } else if (widget.marketType == MSXKlineMarketType.stock) {
        bid?.showAmount?.let((self) => bidAmount = self);
        ask?.showAmount?.let((self) => askAmount = self);

        if ((bid?.price?.toDouble() ?? 0) == 0) {
          bid?.price = null;
          bidAmount = null;
        }
        if ((ask?.price?.toDouble() ?? 0) == 0) {
          ask?.price = null;
          askAmount = null;
        }

      } else {
        bid?.showAmount?.let((self) => bidAmount = self);
        ask?.showAmount?.let((self) => askAmount = self);
      }

      return Container(
        height: 25,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    top: 0,
                    right: 0,
                    bottom: 0,
                    child: AnimatedFractionallySizedBox(
                      widthFactor: bid?.progress ?? 0,
                      heightFactor: 1.0,
                      alignment: Alignment.centerRight,
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeInOut,
                      child: Container(
                        color: context.cvColors().positiveA10,
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        alignment: Alignment.center,
                        child: Text(bidAmount?.toIndentString() ?? '--',
                            style: context.cvColors().textFirst.s12W400),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Container(
                          alignment: Alignment.center,
                          child: Text(bid?.price?.toIndentString() ?? '--',
                              style: context.cvColors().positive.s12W400),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  AnimatedFractionallySizedBox(
                    widthFactor: ask?.progress ?? 0,
                    heightFactor: 1.0,
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeInOut,
                    child: Container(
                      color: context.cvColors().negativeA10,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Container(
                          alignment: Alignment.center,
                          child: Text(ask?.price?.toIndentString() ?? '--',
                              style: context.cvColors().negative.s12W400),
                        ),
                      ),
                      Container(
                        alignment: Alignment.center,
                        child: Text(askAmount?.toIndentString() ?? '--',
                            style: context.cvColors().textFirst.s12W400),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
  }
}
