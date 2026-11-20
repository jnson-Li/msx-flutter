import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_title_value_row_widget.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// 持仓均价变更历史
void showCopyTradeOpenPriceHistoryDialog({
  required BuildContext context,
  required MSXKlineMarketType coinType,
  required MSXFuturesLeaderOrderModel copyTradeM,
}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      enableDrag: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSX_FuturesCopyTradeOpenPriceHistoryDialog(coinType: coinType, copyTradeM: copyTradeM);
      });
}

class MSX_FuturesCopyTradeOpenPriceHistoryDialog extends ConsumerStatefulWidget {
  const MSX_FuturesCopyTradeOpenPriceHistoryDialog({
    super.key,
    required this.coinType,
    required this.copyTradeM,
    this.billLoader,
  });
  final MSXKlineMarketType coinType;
  final MSXFuturesLeaderOrderModel copyTradeM;
  final Future<List<MSXFuturesPositionBillModel>> Function()? billLoader;
  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_FuturesCopyTradeOpenPriceHistoryDialogState();
}

class MSX_FuturesCopyTradeOpenPriceHistoryDialogState
    extends ConsumerState<MSX_FuturesCopyTradeOpenPriceHistoryDialog>
    with SingleTickerProviderStateMixin {
  MSXKlineMarketType get _coinType => widget.coinType;
  late MSXFuturesSymbolModel _symbolM;
  List<MSXFuturesPositionBillModel> _listData = [];

  Future<void> _fetchData() async {
    final symbol = widget.copyTradeM.symbolName;
    final positionSide = widget.copyTradeM.positionSide;
    try {
      final rows = await (widget.billLoader?.call() ??
          MSXFuturesRepository(type: _coinType)
              .copyTradeBillList(symbol: symbol, positionSide: positionSide));
      if (mounted) setState(() => _listData = rows);
    } catch (error) {
      logger.e('跟单仓位变更历史加载失败：${error.runtimeType}');
    }
  }

  @override
  void initState() {
    super.initState();
    _symbolM =
        MSXFuturesDataCenter.getSymbolModel(coinType: _coinType, symbol: widget.copyTradeM.symbolName);
    _fetchData();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      onPanDown: (_) {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: SafeArea(
        child: Container(
          // constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.65),
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            kJCScreenUtil.sheetBottomPadding,
          ),
          decoration: BoxDecoration(
              color: context.cvColors().bgFirst,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _topWidget(),
              const SizedBox(
                height: 10,
              ),
              Container(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.5),
                child: _listBody(),
              ),
              // InkWell(
              //   onTap: () {},
              //   child: Container(
              //     height: 40,
              //     decoration: BoxDecoration(
              //         color: context.cvColors().main,
              //         borderRadius: BorderRadius.circular(5)),
              //     child: Center(
              //       child: Text(
              //         context.l10n().i_know,
              //         style:
              //             context.h2().copyWith(color: context.cvColors().black),
              //       ),
              //     ),
              //   ),
              // )
              MSXCommonButton(
                context.l10n().i_know,
                btnStyle: MSXCommonButtonStyle.black,
                height: 48,
                borderRadius: 24,
                onTap: () {
                  context.popHybrid();
                },
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _topWidget() {
    return MSXCommonDialogHeaderWidget(title: context.l10n().pos_change_title);
  }

  Widget _listBody() {
    return ListView.builder(
      itemCount: _listData.length,
      itemBuilder: (context, index) => _cellWidget(index),
    );
  }

  Widget _cellWidget(int index) {
    MSXFuturesPositionBillModel model = _listData[index];
    final countUnit = _coinType.amountsUnit(ref: ref, symbolModel: _symbolM);
    String dateText =
        DateFormat('yyyy/MM/dd HH:mm').format(DateTime.fromMillisecondsSinceEpoch(model.time));
    final openPriceText = model.entryPrice.decimal.formatString(digits: _symbolM.pricePrecision);
    final sideText = model.openSide == "ADD"
        ? context.l10n().flutter_futures_open_position
        : context.l10n().flutter_futures_close_position;
    final maxF = MSXFuturesDataCenter.getCountPrecision(coinType: _coinType, symbolM: _symbolM);
    // 历史账单只用对应记录的价格和杠杆，数量不可用时显示未知。
    String displaySize(String contracts, String price) {
      final size = Decimal.tryParse(contracts);
      if (size == null) return '--';
      final converted = MSXFuturesDataCenter.zhangDecimalToShowAmounts(
        coinType: _coinType,
        symbolM: _symbolM,
        zhang: size,
        price: price,
        leverage: model.leverage ?? 0,
      );
      final unit = ref.read(futuresStateProvider(type: _coinType)).unitType;
      final digits = Decimal.tryParse(converted)?.scale ?? 0;
      final preservePrecision = unit == MSXUnitType.cont || unit == MSXUnitType.amount;
      return converted.quantityFormat(
          digits: preservePrecision && digits > maxF ? digits : maxF);
    }

    final positionSizeText = displaySize(model.positionSize, model.entryPrice);
    final closeSizeText = displaySize(model.closePositionSize, model.closePrice ?? '');

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.only(left: 12, right: 12),
      decoration: BoxDecoration(
        color: context.cvColors().bgSecond,
        borderRadius: const BorderRadius.horizontal(left: Radius.circular(8)),
      ),
      child: Column(children: [
        MSXJCTitleValueRowWidget(
          title: context.l10n().time,
          value: dateText,
          marginTop: 14,
        ),
        MSXJCTitleValueRowWidget(
          title: context.l10n().jc_entry_price,
          value: openPriceText,
          marginTop: 14,
        ),
        MSXJCTitleValueRowWidget(
          title: context.l10n().jc_direction,
          value: sideText,
          marginTop: 14,
        ),
        MSXJCTitleValueRowWidget(
          title: "${context.l10n().copytrade_position_volume}($countUnit)",
          value: positionSizeText,
          marginTop: 14,
        ),
        MSXJCTitleValueRowWidget(
          title: "${context.l10n().close_pos_number}($countUnit)",
          value: closeSizeText,
          marginTop: 14,
        ),
        const SizedBox(height: 14),
      ]),
    );
  }
}
