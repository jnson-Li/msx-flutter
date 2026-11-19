import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_exact_decimal.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_header_widget.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_helper.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_math_result.dart';

class MSXFuturesCalculatorTargetPage extends ConsumerStatefulWidget {
  const MSXFuturesCalculatorTargetPage({super.key, required this.coinType});
  final MSXKlineMarketType coinType;
  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FuturesCalculatorTargetPageState();
}

class MSX_FuturesCalculatorTargetPageState extends ConsumerState<MSXFuturesCalculatorTargetPage> {
  late Decimal _leverValue;
  late Decimal _maxNominal;
  bool _isShowRedMaxNominal = false;

  late MSXFuturesSymbolModel _symbolM;
  final _amountsController = TextEditingController();
  final _openPriceController = TextEditingController();
  final _rateController = TextEditingController();

  String _marginsText = "";
  String _profitText = "";
  String _closePriceText = "";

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
    _rateController.addListener(() {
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
                  symbolCallback: (p0) {
                    _symbolM = p0;
                    _amountsController.clear();
                    _openPriceController.clear();
                    _rateController.clear();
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
          _resultBody(),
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
          maxAccuracy: symbolM.pricePrecision,
          controller: _openPriceController),
      calculatorTitleInputWidget(
          context: context,
          title: context.l10n().futures_roi,
          unit: "%",
          hintText: context.l10n().futures_roi,
          controller: _rateController),
      // _rowInputItem(title: "合约名称", unit: "BTC"),
    ]);
  }

  Widget _resultBody() {
    return MSXFuturesCalculatorMathResult(itemList: [
      MSXCalculatorMathResultItem(title: context.l10n().target_price, value: _closePriceText),
      MSXCalculatorMathResultItem(title: context.l10n().futures_margin, value: _marginsText),
      MSXCalculatorMathResultItem(title: context.l10n().futures_income, value: _profitText),
    ]);
  }

  void _mathResult() {
    final symbolM = _symbolM;
    final unitType = ref.read(futuresStateProvider(type: widget.coinType)).unitType;
    final sideType = ref.read(calcSideProvider);

    final par = symbolM.tradeContractSize.decimal;
    final maxF = symbolM.coinPrecision;
    final coinUnit = symbolM.coinUnit;
    final isLong = ref.read(calcSideProvider) == MSXLongShortDirection.LONG;
    final amounts = _amountsController.text.decimal;
    final openPrice = _openPriceController.text.decimal;
    final rate = _rateController.text.decimal;

    // if (amounts <= 0.decimal) return;
    // if (openPrice <= 0.decimal) return;
    // if (rate <= 0.decimal) return;

    final zhang = MSXUnitConverter.getZhang(
      unitType: unitType,
      sideType: sideType,
      isUBased: symbolM.isUBased,
      par: par.toString(),
      amounts: amounts.toString(),
      inputPrice: openPrice.toString(),
      newestPrice: openPrice.toString(),
      leverage: _leverValue.toBigInt(),
    ).decimal;
    final positionValue = getCalculatorPositionValue(isUBased: symbolM.isUBased, zhang: zhang, par: par, price: openPrice);
    final isShowRedMaxNominal = positionValue > _maxNominal;

    //占用保证金
    //U本位：保证金 = 数量 * 面值 * 起始保证金率 * 开仓价格
    //币本位：保证金 = 数量 * 面值 * 起始保证金率 / 开仓价格
    var margins = 0.decimal;
    var profit = 0.decimal;
    var profitRate = rate.divideExact(100.decimal);
    var closePrice = 0.decimal;
    if (symbolM.isUBased) {
      margins = (zhang * par * openPrice).divideExact(_leverValue);
      profit = profitRate * margins;
      // final priceDiff = isLong ? (closePrice - openPrice) : (openPrice - closePrice);
      // profit = amounts * par * priceDiff;
      if (isLong) {
        closePrice = (profitRate * openPrice).divideExact(_leverValue) + openPrice;
      } else {
        closePrice = openPrice - (profitRate * openPrice).divideExact(_leverValue);
      }
    } else {
      margins = (zhang * par).divideExact(openPrice * _leverValue);
      profit = profitRate * margins;
      // final priceDiff = isLong ? (1.decimal | openPrice - 1.decimal | closePrice) : (1.decimal | closePrice - 1.decimal | openPrice);
      // profit = amounts * par * priceDiff;
      if (isLong) {
        closePrice = (openPrice * _leverValue).divideExact(_leverValue - profitRate);
      } else {
        closePrice = (openPrice * _leverValue).divideExact(_leverValue + profitRate);
      }
    }
    // profitRate = (profit | margins) * 100.decimal;
    final marginsText = margins.toString().toDecimalString(minDigits: maxF, scale: maxF);
    final profitText = profit.toString().toDecimalString(minDigits: maxF, scale: maxF);
    final closePriceText =
        closePrice.toString().toDecimalString(minDigits: symbolM.pricePrecision, scale: symbolM.pricePrecision);

    setState(() {
      _marginsText = isShowRedMaxNominal ? "--" : "$marginsText $coinUnit";
      _profitText = isShowRedMaxNominal ? "--" : "$profitText $coinUnit";
      _closePriceText = isShowRedMaxNominal ? "--" : "$closePriceText ${symbolM.priceUnit}";
      _isShowRedMaxNominal = isShowRedMaxNominal;
    });
  }
}
