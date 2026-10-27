
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_widgets/msx_maxwidth_container.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_state_button.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCFuturesHistoryTpSlCell extends ConsumerStatefulWidget {
  const MSXJCFuturesHistoryTpSlCell({
    super.key,
    required this.coinType,
    required this.orderModel,
    required this.onTap,
  });

  //
  final MSXKlineMarketType coinType;
  //
  final MSXFuturesOrderModel orderModel;
  //
  final GestureTapCallback? onTap;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFuturesHistoryTpSlCellState();
  }
}

class MSX_JCFuturesHistoryTpSlCellState extends ConsumerState<MSXJCFuturesHistoryTpSlCell> {

  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }
  //
  MSXFuturesOrderModel get _orderModel {
    return widget.orderModel;
  }
  //
  MSXFuturesSymbolModel get _symbolModel {
    return MSXFuturesDataCenter.getSymbolModel(coinType: _coinType, symbol: widget.orderModel.symbol);
  }
  //
  int get _maxF {
    return MSXFuturesDataCenter.getCountPrecision(coinType: _coinType, symbolM: _symbolModel);
  }
  //
  Decimal get _zhangOrigQty {
    return _orderModel.origQty.decimal;
  }
  //
  String get _amountsOrigQty {
    return MSXFuturesDataCenter.zhangDecimalToShowAmounts(coinType: _coinType, symbolM: _symbolModel, zhang: _zhangOrigQty, leverage: _orderModel.leverage, price: _orderModel.quantityDisplayPrice);
  }
  //
  String get _unitText {
    return _coinType.amountsUnit(ref: ref, symbolModel: _symbolModel);
  }
  //
  final _defaultDft = DateFormat('yyyy-MM-dd HH:mm:ss');

  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    // 委托量
    var amountsText = _amountsOrigQty.quantityFormat(digits: _maxF);
    if (_orderModel.closeType == "ALL") {
      amountsText = context.l10n().futures_all_position;
    } else {
      amountsText = "$amountsText $_unitText";
    }
    List<Widget> childrens = [
      _firstRow(),
      const SizedBox(height: 12),
      leftTitleRightValue(
        context: context,
        title: context.l10n().futures_trust_amount, // "委托量",
        value: amountsText,
      ),
    ];
    String priceTypeText = "";
    if (_orderModel.triggerPriceType == "LATEST_PRICE") {
      priceTypeText = context.l10n().jc_latest;
    } else if (_orderModel.triggerPriceType == "MARK_PRICE") {
      priceTypeText = context.l10n().jc_mark;
    } else if (_orderModel.triggerPriceType == "INDEX_PRICE") {
      priceTypeText = context.l10n().jc_index;
    }
    if (_orderModel.triggerProfitPrice.decimal > 0.decimal) {
      // 止盈触发价
      final triggerProfit = _orderModel.triggerProfitPrice.decimal.formatString(digits: _symbolModel.pricePrecision);
      // 止盈委托价
      final profitDelegate = _orderModel.profitDelegateOrderType == "MARKET" ? context.l10n().market_price : _orderModel.profitDelegatePrice;
      final sign = _orderModel.positionSide == "LONG" ? "≥" : "≤";
      childrens.addAll([
        const SizedBox(height: 8),
        leftTitleRightValue(
          context: context,
          title: context.l10n().futures_profit_trigger_price, // "止盈触发价",
          value: "$priceTypeText$sign$triggerProfit"
        ),
        const SizedBox(height: 8),
        leftTitleRightValue(
          context: context,
          title: context.l10n().futures_stop_profit_entrust_price, // "止盈委托价",
          value: "$profitDelegate",
        ),
      ]);
    }
    if (_orderModel.triggerStopPrice.decimal > 0.decimal) {
      // 止损触发价
      final triggerLoss = _orderModel.triggerStopPrice.decimal.formatString(digits: _symbolModel.pricePrecision);
      // 止损委托价
      final lossDelegate = _orderModel.stopDelegateOrderType == "MARKET" ? context.l10n().market_price : _orderModel.stopDelegatePrice;
      final sign = _orderModel.positionSide == "LONG" ? "≤" : "≥";
      childrens.addAll([
        const SizedBox(height: 8),
        leftTitleRightValue(
            context: context,
            title: context.l10n().futures_stop_trigger_price, // "止损触发价",
            value: "$priceTypeText$sign$triggerLoss"
        ),
        const SizedBox(height: 8),
        leftTitleRightValue(
            context: context,
            title: context.l10n().futures_sl_order, // "止损委托价",
            value: "$lossDelegate"
        ),
      ]);
    }
    childrens.addAll([
      const SizedBox(height: 8),
      _secondRow(),
    ]);

    // final borderSide = BorderSide(
    //   width: 1,
    //   color: context.cvColors().inputBackground,
    //   style: BorderStyle.solid,
    // );
    return InkWell(
      onTap:  widget.onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        // decoration: BoxDecoration(
        //   border: Border(
        //     bottom: borderSide,
        //   ),
        // ),
        child: Column(
          children: childrens,
        ),
      ),
    );
  }

  Widget _firstRow() {
    // BTCUSDT 永续
    final singleShowName = widget.orderModel.symbol.toUpperCase().replaceAll("_", "");
    // 永续
    String contractTypeDec = _symbolModel?.contractType.toUpperCase() == "PERPETUAL"
        ? context.l10n().futures_perpetual
        : context.l10n().futures_delivery;
    //
    final createdTime = _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(_orderModel.createdTime));

    // "止盈止损/平多"
    final type = context.l10n().futures_tp_sl;
    final side = _orderModel.positionSide == "LONG" ? context.l10n().futures_close_long : context.l10n().futures_close_short;
    Color color = _orderModel.positionSide == "LONG" ? context.cvColors().red : context.cvColors().green;

    List<Widget> childrens = [
      MSXMaxWidthContainer(
        text: singleShowName,
        maxWidth: 200,
        style: context.cvColors().textFirst.s16W500,
      ),
      Container(
        margin: const EdgeInsets.only(left: 4,),
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(4),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Text(
          contractTypeDec,
          textAlign: TextAlign.left,
          style: context.cvColors().textFirst.s10W500,
        ),
      ),
    ];
    childrens.add(Container(
      padding: const EdgeInsets.only(left: 4, ),
      child: SvgPicture.asset(
        context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
            noDark: true),
        width: 16,
        height: 16,
        colorFilter: ColorFilter.mode(
            context.cvColors().textThird, BlendMode.srcIn),
      ),
    ));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: childrens,
        ),
        const SizedBox(height: 8,),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            historyTypeSideText(
              context: context,
              type: type,
              side: side,
              color: color,
            ),
            Text(
              createdTime,
              textAlign: TextAlign.right,
              style: context.cvColors().textThird.s12W400,
            ),
          ],
        ),
      ],
    );
  }

  Widget _secondRow() {
    //
    final state = MSXJCOrderState.fromValue(_orderModel.state);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          context.l10n().status,
          style: titleTextStyle(context),
        ),
        const Expanded(child: SizedBox()),
        MSXJCFuturesStateButton(
          orderState: state,
        ),
      ],
    );
  }

}

class MSXJCFuturesHistoryTpSlCellShimmer extends StatelessWidget {

  const MSXJCFuturesHistoryTpSlCellShimmer({
    super.key
  });

  @override
  Widget build(BuildContext context) {
    final borderSide = BorderSide(
      width: 1,
      color: context.cvColors().inputBackground,
      style: BorderStyle.solid,
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: borderSide,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(width: 102, height: 15, color: context.cvColors().white).intoShimmer(context),
              const Expanded(child: SizedBox()),
              Row(
                children: [
                  Container(width: 108, height: 11, color: context.cvColors().white).intoShimmer(context),
                  const SizedBox(width: 4.5,),
                  Image.asset(context.asset(MsximageAsset.assetWebpMsxIconsWalletIconNext), width: 5, height: 8),
                ],
              )
            ],
          ),
          const SizedBox(height: 8,),
          Row(
            children: [
              Container(width: 59, height: 13, color: context.cvColors().white).intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 60, height: 20, color: context.cvColors().white).intoShimmer(context),
            ],
          ),
          const SizedBox(height: 8,),
          Row(
            children: [
              Container(width: 24, height: 12, color: context.cvColors().white).intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 26 + 5 + 50 + 3 + 26, height: 13, color: context.cvColors().white).intoShimmer(context),
            ],
          ),
          const SizedBox(height: 8,),
          Row(
            children: [
              Container(width: 24, height: 12, color: context.cvColors().white).intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 60 + 5.5 + 41, height: 13, color: context.cvColors().white).intoShimmer(context),
            ],
          ),
          const SizedBox(height: 8,),
          Row(
            children: [
              Container(width: 24, height: 12, color: context.cvColors().white).intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 60 + 5.5 + 41, height: 13, color: context.cvColors().white).intoShimmer(context),
            ],
          ),
          const SizedBox(height: 8,),
          Row(
            children: [
              Container(width: 24, height: 12, color: context.cvColors().white).intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 60 + 5.5 + 41, height: 13, color: context.cvColors().white).intoShimmer(context),
            ],
          ),
          const SizedBox(height: 8,),
          Row(
            children: [
              Container(width: 24, height: 12, color: context.cvColors().white).intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 60 + 5.5 + 41, height: 13, color: context.cvColors().white).intoShimmer(context),
            ],
          ),
        ],
      ),
    );
  }
}
