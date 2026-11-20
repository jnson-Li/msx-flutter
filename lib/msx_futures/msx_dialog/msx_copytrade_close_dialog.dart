import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_uis/msx_futures_sheet_title_widget.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// 跟单市价平仓的弹窗
void showCopyTradeCloseDialog({
  required BuildContext context,
  bool isAll = false, // 是否是市价全平
  required MSXKlineMarketType coinType,
  required MSXFuturesLeaderOrderModel copyTradeM,
  required GestureTapCallback confirmTap,
}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: true,
      enableDrag: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) => MSX_FuturesCopyTradeCloseDialog(
            coinType: coinType,
            isAll: isAll,
            copyTradeM: copyTradeM,
            confirmTap: confirmTap,
          ));
  // builder: (context) {
  //   return MSX_FuturesStopPLCopyTradeDialog(coinType: coinType, copyTradeM: copyTradeM);
  // });
}

class MSX_FuturesCopyTradeCloseDialog extends ConsumerStatefulWidget {
  const MSX_FuturesCopyTradeCloseDialog(
      {super.key, required this.coinType,
      required this.copyTradeM,
      required this.confirmTap,
      required this.isAll});
  final MSXKlineMarketType coinType;
  final MSXFuturesLeaderOrderModel copyTradeM;
  final bool isAll;
  final GestureTapCallback confirmTap;
  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FuturesCopyTradeCloseDialogState();
}

class MSX_FuturesCopyTradeCloseDialogState extends ConsumerState<MSX_FuturesCopyTradeCloseDialog>
    with SingleTickerProviderStateMixin {
  MSXKlineMarketType get _coinType => widget.coinType;
  late MSXFuturesSymbolModel _symbolM;

  @override
  void initState() {
    super.initState();
    _symbolM =
        MSXFuturesDataCenter.getSymbolModel(coinType: _coinType, symbol: widget.copyTradeM.symbolName);
  }

  @override
  Widget build(BuildContext context) {
    String showName = _symbolM.showName(context);
    String futureType = _symbolM.futureType(context);

    MSXLongShortDirection direction =
        MSXLongShortDirection.fromSting(widget.copyTradeM.positionSide) ?? MSXLongShortDirection.LONG;
    final lever = widget.copyTradeM.positionLeverage.toString();
    String leverTypeText = widget.copyTradeM.positionType == "ISOLATED"
        ? context.l10n().futures_isolated
        : context.l10n().full_warehouse;
    leverTypeText = "$leverTypeText ${lever}X";

    return SafeArea(
      child: Container(
        // constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.65),
        padding: EdgeInsets.fromLTRB(0, 0, 0, kJCScreenUtil.sheetBottomPadding),
        decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              child: MSXJCFuturesSheetTitleWidget(
                coinType: _coinType,
                title: widget.isAll
                    ? context.l10n().futures_market_price_close_all
                    : context.l10n().futures_market_price_close,
                singleShowName: showName,
                futureType: futureType,
                direction: direction,
                leverTypeText: leverTypeText,
              ),
            ),

            _headerWidget(),
            // InkWell(
            //   onTap: widget.confirmTap,
            //   child: Container(
            //     height: 40,
            //     margin: const EdgeInsets.all(16),
            //     decoration: BoxDecoration(
            //         color: context.cvColors().main,
            //         borderRadius: BorderRadius.circular(5)),
            //     child: Center(
            //       child: Text(
            //         context.l10n().confirm,
            //         style:
            //             context.h2().copyWith(color: context.cvColors().black),
            //       ),
            //     ),
            //   ),
            // )
            const SizedBox(
              height: 20,
            ),
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: MSXCommonButton(
                  context.l10n().confirm,
                  btnStyle: MSXCommonButtonStyle.black,
                  height: 48,
                  borderRadius: 24,
                  onTap: widget.confirmTap,
                ))
          ],
        ),
      ),
    );
  }

  Widget _headerWidget() {
    // bool isLong = widget.copyTradeM.toPostionModel().isLong;
    // 最新价展示和估算与盘口共用价格来源；当前币对随最近成交刷新。
    final latestPrice = ref.watch(futuresStateProvider(type: _coinType)
        .select((v) => v.latestTradeOrTickerPriceFor(_symbolM.symbol)));
    // final markPriceM = ref.watch(futuresStateProvider(type: _coinType).select((v) => v.allMarkPriceMap))[_symbolM.symbol];

    final entryPrice =
        widget.copyTradeM.positionEntryPrice.decimal.formatString(digits: _symbolM.pricePrecision);
    final entryPriceText = "$entryPrice ${_symbolM.priceUnit}";

    final digits = _symbolM.pricePrecision;
    final newestPrice = latestPrice.isEmpty ? '--' : latestPrice.decimal.formatString(digits: digits);
    // final markPrice = markPriceM?.p.decimal.formatString(digits: digits);
    final newestPriceText = "$newestPrice ${_symbolM.priceUnit}";
    // final markPriceText = "$markPrice ${_symbolM.priceUnit}";

    final amount = MSXFuturesDataCenter.zhangDecimalToShowAmounts(
      coinType: _coinType,
      symbolM: _symbolM,
      zhang: widget.copyTradeM.positionContracts.decimal,
      price: latestPrice,
      leverage: widget.copyTradeM.positionLeverage,
    );
    final maxF = MSXFuturesDataCenter.getCountPrecision(coinType: _coinType, symbolM: _symbolM);
    final amountText =
        "${amount.quantityFormat(digits: maxF)} ${_coinType.amountsUnit(ref: ref, symbolModel: _symbolM)}";

    final math =
        MSXFuturesPositionMath(coinType: _coinType, position: widget.copyTradeM.toPostionModel());
    final floatProfit = math.mathFloatProfit(isMathOwn: true);
    final floatProfitText =
        "${floatProfit.decimal.formatString(digits: _symbolM.coinPrecision)} ${_symbolM.coinUnit}";
    // 盈亏值的颜色
    Color pnlValueColor =
        floatProfit.decimal < 0.decimal ? context.cvColors().negative : context.cvColors().positive;

    final lTextStyle = context.cvColors().textThird.s14W400;
    final rTextStyle = context.cvColors().textFirst.s14W500;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        children: [
          SizedBox(
            height: 30,
            child: Row(
              children: [
                Text(context.l10n().futures_entry_price, style: lTextStyle),
                const Spacer(),
                Text(entryPriceText, style: rTextStyle),
              ],
            ),
          ),
          SizedBox(
            height: 30,
            child: Row(
              children: [
                Text(context.l10n().jc_current_price, style: lTextStyle),
                const Spacer(),
                Text(newestPriceText, style: rTextStyle),
              ],
            ),
          ),
          SizedBox(
            height: 30,
            child: Row(
              children: [
                Text(context.l10n().count, style: lTextStyle),
                const Spacer(),
                Text(amountText, style: rTextStyle),
              ],
            ),
          ),
          SizedBox(
            height: 30,
            child: Row(
              children: [
                Text(context.l10n().futures_expected_pl, style: lTextStyle),
                const Spacer(),
                Text(floatProfitText, style: rTextStyle.copyWith(color: pnlValueColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
