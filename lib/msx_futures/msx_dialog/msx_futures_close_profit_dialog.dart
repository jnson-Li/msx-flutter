import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_position_history_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// 仓位历史,平仓盈亏弹出框
void showFuturesCloseProfitDialog(
    {required BuildContext context,
    required MSXKlineMarketType coinType,
    required MSXJCPositionHistoryModel historyModel,
    MSXFuturesSymbolModel? symbolModel}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXFuturesCloseProfitDialog(
            coinType: coinType, historyModel: historyModel, symbolModel: symbolModel);
      });
}

class MSXFuturesCloseProfitDialog extends ConsumerStatefulWidget {
  const MSXFuturesCloseProfitDialog(
      {super.key, required this.coinType, required this.historyModel,
      this.marketDataRepository, this.symbolModel});

  final MSXJCPositionHistoryModel historyModel;
  final MSXFuturesMarketDataRepository? marketDataRepository;
  final MSXFuturesSymbolModel? symbolModel;

  final MSXKlineMarketType coinType;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXFuturesCloseProfitDialogState();
  }
}

class MSXFuturesCloseProfitDialogState extends ConsumerState<MSXFuturesCloseProfitDialog> {
  MSXJCPositionHistoryModel get _historyModel {
    return widget.historyModel;
  }

  MSXFuturesSymbolModel? get _symbolModel {
    if (widget.symbolModel != null) return widget.symbolModel;
    final repository = widget.marketDataRepository ?? MSXFuturesMarketDataRepository.instance;
    final symbolModel = repository.symbol(widget.coinType, _historyModel.symbol);
    return symbolModel;
  }

  Color _getPnlValueColor(String? closeProfit) {
    final closeProfitDecimal = closeProfit?.decimal ?? 0.decimal;
    late Color valueColor = context.cvColors().textFirst;
    if (closeProfitDecimal > 0.decimal) {
      valueColor = context.cvColors().positive;
    } else if (closeProfitDecimal < 0.decimal) {
      valueColor = context.cvColors().negative;
    }
    return valueColor;
  }

  MSXUnitType get _unitType {
    return ref.read(futuresStateProvider(type: widget.coinType)).unitType;
  }

  /// 平仓数量单位
  String get _amountsUnit {
    final bool foreType = _symbolModel!.contractType != "PREDICT" ? false : true;
    final amountsUnit = foreType == true
        ? "USDT"
        : widget.coinType.amountsUnit(ref: ref, unitType: _unitType, symbolModel: _symbolModel);
    return amountsUnit;
  }

  int get _maxF {
    return MSXFuturesDataCenter.getCountPrecision(coinType: widget.coinType, symbolM: _symbolModel!);
  }

  String _amountNum(String? closePosition) {
    final closePositionSize = closePosition?.decimal ?? 0.decimal;
    final origQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
      unitType: _unitType,
      isUBased: widget.coinType.isUBased,
      zhang: closePositionSize,
      par: _symbolModel!.tradeContractSize,
      price: _historyModel.closeOpenPrice ?? "0.0",
      lever: _historyModel.startLeverage ?? 0,
    );
    final origQtyValue = origQtyAmount.quantityFormat(digits: _maxF);
    return origQtyValue;
  }

  @override
  Widget build(BuildContext context) {
    final quoteCoin = _symbolModel?.quoteCoin.toUpperCase();
    final settlementCoin = widget.coinType.isUBased
        ? _symbolModel?.quoteCoin.toUpperCase()
        : _symbolModel?.baseCoin.toUpperCase();
    final settlementCoinPrecision = _symbolModel?.coinPrecision ?? 8;
    final quoteCoinDisplayPrecision = _symbolModel?.quoteCoinDisplayPrecision ?? 8;
    final pricePrecision = _symbolModel?.pricePrecision ?? 8;
    // 平仓盈亏
    final closeProfit =
        widget.historyModel.closeProfit?.toDecimalString(scale: settlementCoinPrecision) ?? "--";
    final normalCloseProfit =
        _historyModel.normalCloseProfit?.toDecimalString(scale: settlementCoinPrecision);
    final closeOpenPrice =
        '${_historyModel.closeOpenPrice?.toDecimalString(minDigits: pricePrecision, scale: pricePrecision) ?? '--'} $quoteCoin';
    final closePrice =
        '${_historyModel.closePrice?.toDecimalString(minDigits: pricePrecision, scale: pricePrecision) ?? '--'} $quoteCoin';
    logger.i('[zoe]- quoteCoinDisplayPrecision: $quoteCoinDisplayPrecision');
    logger.i('[zoe]- pricePrecision: $pricePrecision');
    logger.i('[zoe]- _historyModel.closeOpenPrice: ${_historyModel.closeOpenPrice}');
    logger.i('[zoe]- _historyModel.closePrice: ${_historyModel.closePrice}');
    logger.i('[zoe]- closeOpenPrice: $closeOpenPrice');
    logger.i('[zoe]- closePrice: $closePrice');
    return SafeArea(
      child: Container(
        padding: EdgeInsets.only(
          top: 0,
          right: 16,
          left: 16,
          bottom: kJCScreenUtil.sheetBottomPadding,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MSXCommonDialogHeaderWidget(),
            const SizedBox(
              height: 12,
            ),
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 14),
              child: _buildRowItemWidget(
                  titleStr: context.l10n().realized_pnl,
                  titleStyle: context.cvColors().textFirst.s16W600,
                  valueStr: '$closeProfit $settlementCoin',
                  valueStyle: _getPnlValueColor(_historyModel.closeProfit).s16W600),
            ),
            const MSXCommonDividerLine(),
            const SizedBox(
              height: 10,
            ),
            // 平仓盈亏
            Visibility(
              visible:
                  (_historyModel.normalClosePositionSize?.decimal ?? Decimal.zero) > Decimal.zero,
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _buildRowItemWidget(
                    titleStr: context.l10n().realized_pnl,
                    titleStyle: context.cvColors().textThird.s14W400,
                    valueStr: '$normalCloseProfit $settlementCoin',
                    valueStyle: _getPnlValueColor(_historyModel.normalCloseProfit).s14W400),
              ),
            ),
            Visibility(
              // 接管资金
              visible: (_historyModel.liqPositionSize?.decimal ?? Decimal.zero) > Decimal.zero,
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _buildRowItemWidget(
                    titleStr: context.l10n().futures_close_takeover_Funds,
                    titleStyle: context.cvColors().textThird.s14W400,
                    valueStr:
                        '${_historyModel.liqFund?.toDecimalString(scale: settlementCoinPrecision)} $settlementCoin',
                    valueStyle: _getPnlValueColor(_historyModel.liqFund).s14W400),
              ),
            ),
            Visibility(
              visible:
                  (_historyModel.normalClosePositionSize?.decimal ?? Decimal.zero) > Decimal.zero,
              child: Container(
                margin: const EdgeInsets.fromLTRB(0, 12, 0, 0),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: context.cvColors().bgSecond, borderRadius: BorderRadius.circular(6)),
                child: Column(
                  children: [
                    _buildRowItemWidget(
                      titleStr: context.l10n().futures_close_position,
                      titleStyle: context.cvColors().textFirst.s14W500,
                    ),
                    // 开仓均价
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _buildRowItemWidget(
                          titleStr: context.l10n().futures_avg_open_price,
                          titleStyle: context.cvColors().textThird.s12W400,
                          valueStr: closeOpenPrice,
                          valueStyle: context.cvColors().textFirst.s12W400),
                    ),
                    // 平仓均价
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: _buildRowItemWidget(
                          titleStr: context.l10n().futures_avg_close_price,
                          titleStyle: context.cvColors().textThird.s12W400,
                          valueStr: closePrice,
                          valueStyle: context.cvColors().textFirst.s12W400),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: _buildRowItemWidget(
                          titleStr: context.l10n().close_position_size,
                          titleStyle: context.cvColors().textThird.s12W400,
                          valueStr:
                              '${_amountNum(_historyModel.normalClosePositionSize)} $_amountsUnit',
                          valueStyle: context.cvColors().textFirst.s12W400),
                    ),
                  ],
                ),
              ),
            ),
            Visibility(
              visible: (_historyModel.liqPositionSize?.decimal ?? Decimal.zero) > Decimal.zero,
              child: Container(
                margin: const EdgeInsets.fromLTRB(0, 12, 0, 0),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: context.cvColors().bgSecond, borderRadius: BorderRadius.circular(6)),
                child: Column(
                  children: [
                    _buildRowItemWidget(
                      titleStr: context.l10n().futures_forced_liquidation,
                      titleStyle: context.cvColors().main.s14W500,
                    ),
                    // 强平价格
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _buildRowItemWidget(
                          titleStr: context.l10n().futures_liquidation_price,
                          titleStyle: context.cvColors().textThird.s12W400,
                          valueStr:
                              '${_historyModel.liqPrice?.toDecimalString(scale: quoteCoinDisplayPrecision) ?? '--'} ${_symbolModel?.quoteCoin.toUpperCase()}',
                          valueStyle: context.cvColors().textFirst.s12W400),
                    ),
                    // 破产价格
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: _buildRowItemWidget(
                          titleStr: context.l10n().futures_bankruptcy_price,
                          titleStyle: context.cvColors().textThird.s12W400,
                          valueStr:
                              '${_historyModel.bankPrice?.toDecimalString(scale: quoteCoinDisplayPrecision) ?? '--'} ${_symbolModel?.quoteCoin.toUpperCase()}',
                          valueStyle: context.cvColors().textFirst.s12W400),
                    ),
                    // 强平数量
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: _buildRowItemWidget(
                          titleStr: context.l10n().close_position_size,
                          titleStyle: context.cvColors().textThird.s12W400,
                          valueStr: '${_amountNum(_historyModel.liqPositionSize)} $_amountsUnit',
                          valueStyle: context.cvColors().textFirst.s12W400),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(
              height: 16,
            ),
            MSXCommonButton(
              context.l10n().jc_sure,
              btnStyle: MSXCommonButtonStyle.black,
              height: 48,
              borderRadius: 24,
              onTap: () => context.pop(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRowItemWidget(
      {String titleStr = '', String valueStr = '', TextStyle? titleStyle, TextStyle? valueStyle}) {
    return Row(
      children: [
        Text(
          titleStr,
          style: titleStyle ?? context.cvColors().textThird.s12W400,
        ),
        const Spacer(),
        Text(
          valueStr,
          style: valueStyle ?? context.cvColors().textFirst.s12W400,
        ),
      ],
    );
  }
}
