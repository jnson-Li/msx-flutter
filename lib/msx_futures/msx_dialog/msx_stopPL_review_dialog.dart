import 'package:msx/msx_common/msx_common_export.dart';

import 'package:msx/msx_home_futures/msx_widgets/msx_title_value_row_widget.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// 查看止盈止损的弹窗
void showStopPLReviewDialog({
  required BuildContext context,
  required MSXKlineMarketType coinType,
  required MSXFuturesOrderModel orderM,
}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(MSXUIConstants.px_20))),
      builder: (context) {
        return MSXFuturesStopPLReviewDialog(coinType: coinType, orderM: orderM);
      });
}

class MSXFuturesStopPLReviewDialog extends ConsumerStatefulWidget {
  const MSXFuturesStopPLReviewDialog(
      {super.key, required this.coinType, required this.orderM});
  final MSXKlineMarketType coinType;
  final MSXFuturesOrderModel orderM;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_FuturesStopPLReviewDialogState();
}

class MSX_FuturesStopPLReviewDialogState
    extends ConsumerState<MSXFuturesStopPLReviewDialog>
    with SingleTickerProviderStateMixin {
  MSXKlineMarketType get _coinType => widget.coinType;
  late MSXFuturesSymbolModel _symbolM;

  @override
  void initState() {
    super.initState();
    _symbolM = MSXFuturesDataCenter.getSymbolModel(
        coinType: _coinType, symbol: widget.orderM.symbol);
  }

  @override
  Widget build(BuildContext context) {
    final orderM = widget.orderM;
    String priceTypeText = "";
    final triggerPriceType = orderM.type == "ENTRUST"
        ? orderM.delegateTriggerPriceType
        : orderM.triggerPriceType;
    if (triggerPriceType == "LATEST_PRICE") {
      priceTypeText = context.l10n().jc_latest;
    } else if (triggerPriceType == "MARK_PRICE") {
      priceTypeText = context.l10n().jc_mark;
    } else if (triggerPriceType == "INDEX_PRICE") {
      priceTypeText = context.l10n().jc_index;
    }
    final triggerProfit = orderM.triggerProfitPrice.decimal
        .formatString(digits: _symbolM.pricePrecision);
    final triggerLoss = orderM.triggerStopPrice.decimal
        .formatString(digits: _symbolM.pricePrecision);
    final profitDelegate = orderM.profitDelegateOrderType == "MARKET"
        ? context.l10n().market_price
        : orderM.profitDelegatePrice;
    final lossDelegate = orderM.stopDelegateOrderType == "MARKET"
        ? context.l10n().market_price
        : orderM.stopDelegatePrice;

    var titlevalueChildren = [];
    if (orderM.triggerProfitPrice.decimal > 0.decimal) {
      titlevalueChildren.addAll([
        MSXJCTitleValueRowWidget(
          marginTop: 16,
          title: context.l10n().futures_profit_trigger_price,
          value: "$priceTypeText $triggerProfit",
        ),
        MSXJCTitleValueRowWidget(
          marginTop: 16,
          title: context.l10n().futures_stop_profit_entrust_price,
          value: "$profitDelegate",
        ),
      ]);
    } else {
      titlevalueChildren.addAll([
        MSXJCTitleValueRowWidget(
          marginTop: 16,
          title: context.l10n().futures_profit_trigger_price,
          value: "--",
        ),
        MSXJCTitleValueRowWidget(
          marginTop: 16,
          title: context.l10n().futures_stop_profit_entrust_price,
          value: "--",
        ),
      ]);
    }
    if (orderM.triggerStopPrice.decimal > 0.decimal) {
      titlevalueChildren.addAll([
        MSXJCTitleValueRowWidget(
          marginTop: 16,
          title: context.l10n().futures_stop_trigger_price,
          value: "$priceTypeText $triggerLoss",
        ),
        MSXJCTitleValueRowWidget(
          marginTop: 16,
          title: context.l10n().futures_sl_order,
          value: "$lossDelegate",
        ),
      ]);
    } else {
      titlevalueChildren.addAll([
        MSXJCTitleValueRowWidget(
          marginTop: 16,
          title: context.l10n().futures_stop_trigger_price,
          value: "--",
        ),
        MSXJCTitleValueRowWidget(
          marginTop: 16,
          title: context.l10n().futures_sl_order,
          value: "--",
        ),
      ]);
    }

    return Container(
      // constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.65),
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 28),
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(MSXUIConstants.px_20))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Container(
          //   alignment: Alignment.centerLeft,
          //   child: Text(
          //     context.l10n().futures_tp_sl,
          //     style: TextStyle(
          //         fontSize: 17,
          //         fontWeight: FontWeight.w600,
          //         color: context.cvColors().textFirst),
          //   ),
          // ),
          MSXCommonDialogHeaderWidget(
            title: context.l10n().futures_tp_sl,
            isShowCloseBtn: false,
          ),
          const SizedBox(
            height: MSXUIConstants.px_16,
          ),
          ...titlevalueChildren,
          const SizedBox(
            height: MSXUIConstants.px_30,
          ),
          MSXCommonButton(
            context.l10n().i_know,
            btnStyle: MSXCommonButtonStyle.black,
            height: 48,
            borderRadius: 24,
            onTap: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
            },
          )
        ],
      ),
    );
  }
}
