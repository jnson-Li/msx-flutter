import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_top_title_bottom_value.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_tpsl/msx_tpsl_all_dialog.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';

/// 止盈止损弹框全部cell
class MSXPositionTpslAllCell extends ConsumerStatefulWidget {
  const MSXPositionTpslAllCell(
      {super.key,
      required this.positionM,
      required this.orderM,
      required this.coinType,
      required this.cancelEntrustBlock});

  /// 持仓数据模型
  final MSXFuturesPositionModel positionM;
  // 订单数据模型
  final MSXFuturesOrderModel orderM;
  // 币种
  final MSXKlineMarketType coinType;

  // 撤销订单
  final Function(MSXFuturesOrderModel)? cancelEntrustBlock;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXPositionTpslAllCellState();
  }
}

class MSXPositionTpslAllCellState extends ConsumerState<MSXPositionTpslAllCell> {
  // 订单类型
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  // 订单数据模型
  MSXFuturesOrderModel get _orderM {
    return widget.orderM;
  }

  // 当前订单的交易对模型
  MSXFuturesSymbolModel? _symbolM;

  @override
  void initState() {
    _initData();
    super.initState();
  }

  @override
  void didUpdateWidget(covariant MSXPositionTpslAllCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orderM != widget.orderM) {
      _symbolM = MSXFuturesDataCenter.getSymbolModel(coinType: _coinType, symbol: _orderM.symbol);
    }
  }

  void _initData() {
    _symbolM = MSXFuturesDataCenter.getSymbolModel(coinType: _coinType, symbol: _orderM.symbol);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 16),
        // decoration: BoxDecoration(
        //   border: Border(
        //     bottom: BorderSide(
        //       color: context.cvColors().borderGutter,
        //       width: 1,
        //     ),
        //   ),
        // ),
        child: Column(
          children: [_cellDataThirdRow(), _cellDataFourthRow(), _cellDataButtons()],
        ));
  }

  // 第三行数据
  Widget _cellDataThirdRow() {
    String priceTypeText = "";
    if (_orderM.triggerPriceType == "LATEST_PRICE") {
      priceTypeText = context.l10n().jc_latest;
    } else if (_orderM.triggerPriceType == "MARK_PRICE") {
      priceTypeText = context.l10n().jc_mark;
    } else if (_orderM.triggerPriceType == "INDEX_PRICE") {
      priceTypeText = context.l10n().jc_index;
    }

    // final triggerProfit = _orderM.triggerProfitPrice.decimal
    //     .formatString(digits: _symbolM!.pricePrecision);
    // final triggerLoss = _orderM.triggerStopPrice.decimal
    //     .formatString(digits: _symbolM!.pricePrecision);
    final triggerProfit = _orderM.triggerProfitPrice.decimal == Decimal.zero
        ? '--'
        : '${_orderM.triggerProfitPrice.decimal.formatString(digits: _symbolM!.pricePrecision)}($priceTypeText)';
    final triggerLoss = _orderM.triggerStopPrice.decimal == Decimal.zero
        ? '--'
        : '${_orderM.triggerStopPrice.decimal.formatString(digits: _symbolM!.pricePrecision)}($priceTypeText)';

    return Padding(
      padding: const EdgeInsets.only(top: 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: MSXJCTopTitleBottomValue(
              title: context.l10n().futures_take_profit,
              value: triggerProfit,
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
              child: MSXJCTopTitleBottomValue(
                  title: context.l10n().futures_stop_loss, value: triggerLoss)),
          Expanded(
              child: MSXJCTopTitleBottomValue(
                  title: context.l10n().futures_trust_amount,
                  value: context.l10n().futures_all_position,
                  alignment: Alignment.centerRight)),
        ],
      ),
    );
  }

  /// 盈利
  String get _getProfit {
    final isLong = _orderM.positionSide == 'LONG';

    /// 张数
    final zhang = _orderM.positionSize.decimal;

    /// 止盈委托价格
    final triggerProfit = _orderM.triggerProfitPrice.decimal;
    final par = _symbolM?.contractSize.decimal ?? Decimal.zero;

    if (triggerProfit <= Decimal.zero) {
      return '--';
    }

    /// 持仓价格
    Decimal res = 0.decimal;
    final entryPrice = widget.positionM.entryPrice.decimal;
    if (isLong) {
      res = zhang * par * (triggerProfit - entryPrice);
    } else {
      res = zhang * par * (entryPrice - triggerProfit);
    }
    return res.formatString(digits: _symbolM?.coinPrecision ?? 2);
  }

  /// 亏损
  String get _getLoss {
    final isLong = _orderM.positionSide == 'LONG';

    /// 张数
    final zhang = _orderM.positionSize.decimal;

    /// 止盈委托价格
    final triggerLoss = _orderM.triggerStopPrice.decimal;
    final par = _symbolM?.contractSize.decimal ?? Decimal.zero;
    if (triggerLoss <= Decimal.zero) {
      return '--';
    }

    /// 持仓价格
    Decimal res = 0.decimal;
    final entryPrice = widget.positionM.entryPrice.decimal;
    if (isLong) {
      res = zhang * par * (triggerLoss - entryPrice);
    } else {
      res = zhang * par * (entryPrice - triggerLoss);
    }
    return res.formatString(digits: _symbolM?.coinPrecision ?? 2);
  }

  // 第四行数据
  Widget _cellDataFourthRow() {
    return Padding(
      padding: const EdgeInsets.only(
        top: 16,
      ),
      child: InkWell(
        onTap: () {},
        child: Row(
          children: [
            Row(
              children: [
                Text(
                  '${context.l10n().futures_tpsl_estimated_Earnings}:',
                  style: context.cvColors().textThird.s12W400,
                ),
                const SizedBox(width: 4),
                Text(
                  _getProfit,
                  style: _getProfit == '--'
                      ? context.cvColors().textFirst.s12W400
                      : context.cvColors().tradeBuy.s12W400,
                ),
                Text(
                  '/',
                  style: context.cvColors().textThird.s12W400,
                ),
                Text(
                  _getLoss,
                  style: _getLoss == '--'
                      ? context.cvColors().textFirst.s12W400
                      : context.cvColors().tradeSell.s12W400,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _cellDataButtons() {
    return Container(
      height: 30,
      margin: const EdgeInsets.only(top: 16),
      child: Row(
        children: [
          Expanded(
            child: _cellDataButton(context.l10n().jc_edit, 0),
          ),
          const SizedBox(
            width: 12,
          ),
          Expanded(
            child: _cellDataButton(context.l10n().futures_tpsl_cancel_order, 1),
          ),
        ],
      ),
    );
  }

  // 一个按钮的样式
  Widget _cellDataButton(
    String title,
    int index,
  ) {
    return InkWell(
      onTap: () {
        if (index == 0) {
          final positionM = _orderM.toPostionModel();
          final longshortType =
              _orderM.positionSide == "LONG" ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT;
          final position = MSXFuturesDataCenter.getPositionModel(
              coinType: _coinType, longshortType: longshortType, symbol: _orderM.symbol);
          positionM.leverage = position.leverage;

          ref
              .read(stopPLProvider(
                      coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.fixed)
                  .notifier)
              .state = MSXFuturesStopPLState.init();
          ref
              .read(
                  stopPLProvider(coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.all)
                      .notifier)
              .state = MSXFuturesStopPLState.init();
          final isEditAll = _orderM.closeType == "ALL";
          showTpslSettingDialog(
              context: context,
              coinType: _coinType,
              positionM: positionM,
              isSelectedAll: isEditAll,
              isUpdate: true);
        } else if (index == 1) {
          widget.cancelEntrustBlock?.call(_orderM);
        }
      },
      child: Container(
        height: 28,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(100),
          color: context.cvColors().bgSecond,
        ),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: AutoSizeText(
          title,
          minFontSize: 8,
          maxLines: 1,
          style: context.cvColors().textFirst.s12W500,
        ),
      ),
    );
  }
}
