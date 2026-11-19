import 'package:msx/msx_futures/msx_math/msx_futures_mark_risk.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_exact_decimal.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_risk_adapter.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_header_widget.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_helper.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_math_result.dart';

class MSXFuturesCalculatorForcePricePage extends ConsumerStatefulWidget {
  const MSXFuturesCalculatorForcePricePage({super.key, required this.coinType});
  final MSXKlineMarketType coinType;
  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FuturesCalculatorForcePricePageState();
}

class MSX_FuturesCalculatorForcePricePageState extends ConsumerState<MSXFuturesCalculatorForcePricePage> {
  late Decimal _leverValue;
  late Decimal _maxNominal;
  bool _isShowRedMaxNominal = false;
  bool _isShowMarginTips = false; // 余额不满足开此仓位的最少起始保证金

  late MSXFuturesSymbolModel _symbolM;
  final _amountsController = TextEditingController();
  final _openPriceController = TextEditingController();
  final _balanceController = TextEditingController();

  String _forcePriceText = "";

  @override
  void initState() {
    super.initState();
    _symbolM = ref.read(calculatorSymbolMProvider(widget.coinType));
    final initial = calculatorInitialLeverage(ref, widget.coinType, _symbolM.symbol);
    _leverValue = initial.leverage.decimal;
    _maxNominal = initial.maxNominal;
    _amountsController.addListener(() {
      _mathResult();
    });
    _openPriceController.addListener(() {
      _mathResult();
    });
    _balanceController.addListener(() {
      _mathResult();
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(calcSideProvider, (previous, next) {
      _mathResult();
    });
    // 监听单位类型的变化
    ref.listen(futuresStateProvider(type: widget.coinType).select((v) => v.unitType), (previous, next) {
      if (next == MSXUnitType.cont) {
        _amountsController.text = _amountsController.text.decimal.scaleString(digits: 0);
      }
      setState(() {});
      _mathResult();
    });
    return SingleChildScrollView(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                MSXFuturesCalculatorHeaderWidget(
                  coinType: widget.coinType,
                  isShowRedMaxNominal: _isShowRedMaxNominal,
                  isShowPositionType: true,
                  symbolCallback: (p0) {
                    _symbolM = p0;
                    _amountsController.clear();
                    _openPriceController.clear();
                    _balanceController.clear();
                    _mathResult();
                  },
                  leverCallback: (lever) {
                    _leverValue = lever.decimal;
                    _mathResult();
                  },
                  maxNominalCallback: (p0) {
                    _maxNominal = p0;
                  },
                ),
                _formBody(),
              ],
            ),
          ),
          _resultBody()
        ],
      ),
    );
  }

  Widget _formBody() {
    final symbolM = _symbolM;
    final amountsUnit = widget.coinType.amountsUnit(ref: ref, symbolModel: symbolM);
    final maxF = MSXFuturesDataCenter.getCountPrecision(coinType: widget.coinType, symbolM: _symbolM);
    return Column(children: [
      calculatorTitleInputWidget(
        context: context,
        title: context.l10n().count,
        unit: amountsUnit,
        hintText: context.l10n().count,
        controller: _amountsController,
        isShowUnitArrow: true,
        maxAccuracy: maxF,
        onTapUnit: () {
          showUnitSettingDialog(context: context, coinType: widget.coinType, symbolM: symbolM);
        },
      ),
      calculatorTitleInputWidget(
        context: context,
        title: context.l10n().openPrice,
        unit: symbolM.priceUnit,
        hintText: context.l10n().price,
        controller: _openPriceController,
        maxAccuracy: symbolM.pricePrecision,
      ),
      calculatorTitleInputWidget(
        context: context,
        title: context.l10n().futures_account_balance,
        unit: symbolM.coinUnit,
        hintText: context.l10n().futures_enter_account_balance,
        controller: _balanceController,
        maxAccuracy: symbolM.pricePrecision,
      ),
      // calculatorInputRowWidget(context: context, title: "平仓价格", unit: "USDT", hintText: "价格"),
      // _rowInputItem(title: "合约名称", unit: "BTC"),
      if (_isShowMarginTips) Container(
        margin: const EdgeInsets.only(top: 16),
        alignment: Alignment.centerLeft,
        child: Text(
          context.l10n().calculator_liq_price_margin_tips,
          style: context.h4().copyWith(fontSize: 14, color: context.cvColors().red),
        ),
      ),
    ]);
  }

  Widget _resultBody() {
    return MSXFuturesCalculatorMathResult(
      itemList: [
        MSXCalculatorMathResultItem(title: context.l10n().futures_liq_price, value: _forcePriceText),
      ],
      resultInfo: context.l10n().calculator_liq_price_result_info,
    );
  }

  // 单仓模拟：输入余额作为保证金，开仓价作为模拟参考价格。
  // 强平边界仍按候选标记价计算维持保证金，并校验该价格对应的风险档位。
  void _mathResult() {
    final symbolM = _symbolM;
    final isUBased = symbolM.isUBased;
    final par = symbolM.tradeContractSize.decimal;
    final maxF = symbolM.pricePrecision;
    final priceUnit = symbolM.priceUnit;
    final isLong = ref.read(calcSideProvider) == MSXLongShortDirection.LONG;
    final openPrice = _openPriceController.text.decimal;
    final amounts = _amountsController.text.decimal;
    final unitType = ref.read(futuresStateProvider(type: widget.coinType)).unitType;
    final sideType = ref.read(calcSideProvider);

    final zhang = MSXUnitConverter.getZhang(
      unitType: unitType,
      sideType: sideType,
      isUBased: isUBased,
      par: par.toString(),
      amounts: amounts.toString(),
      inputPrice: openPrice.toString(),
      newestPrice: openPrice.toString(),
      leverage: _leverValue.toBigInt(),
    ).decimal;

    // if (openPrice <= 0.decimal) return;

    final positionValue = getCalculatorPositionValue(isUBased: isUBased, zhang: zhang, par: par, price: openPrice);
    final isShowRedMaxNominal = positionValue > _maxNominal;

    final positionMargin = _balanceController.text.decimal;
    final isShowMarginTips = positionMargin < positionValue.divideExact(_leverValue);
    final simulated = MSXFuturesPositionModel.fromMap({
      'symbol': symbolM.symbol,
      'positionSide': isLong ? 'LONG' : 'SHORT',
      'positionType': 'ISOLATED',
      'positionSize': zhang.toString(),
      'entryPrice': openPrice.toString(),
    });
    final risk = MSXFuturesRiskAdapter.position(
        coinType: widget.coinType, position: simulated, symbol: symbolM,
        referencePrice: openPrice);
    final result = MSXFuturesMarkRisk.liquidation(
        positions: [risk], symbol: symbolM.symbol, balance: positionMargin);
    final forcePriceText = isShowRedMaxNominal || positionMargin <= Decimal.zero || result == null
        ? "--" : "${result.format(maxF)} $priceUnit";

    setState(() {
      _forcePriceText = forcePriceText;
      _isShowRedMaxNominal = isShowRedMaxNominal;
      _isShowMarginTips = isShowMarginTips;
    });
  }

}
