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
  Decimal _leverValue = 20.decimal;
  Decimal _maxNominal = 0.decimal;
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

  // 强平价格计算公式
  // 注意：逐仓情况下，用户输入的余额将作为仓位保证金，即计算过程中仓位保证金 = 余额，全仓情况下，用户输入余额为合约账户余额，将用做全仓仓位的保证金。
  // U本位
  // 维持保证金 = 开仓价*张数*面值*维持保证金率
  // 逐仓
  // 强平条件：仓位保证金 + 浮动盈亏 ≤ 维持保证金 将发生强平事件；
  // 多仓：
  // 强平价格 = （维持保证金 - 仓位保证金）/（张数*面值）+开仓价
  // 空仓：
  // 强平价格 = （仓位保证金 - 维持保证金）/ (张数*面值）+开仓价
  // 全仓
  // 强平条件：余额 + 浮动盈亏 ≤ 维持保证金 将发生强平事件；
  // 多仓：
  // 强平价格 = （维持保证金 - 余额）/（张数*面值）+开仓价
  // 空仓：
  // 强平价格 = （余额 - 维持保证金）/ (张数*面值）+开仓价
  // 币本位
  // 维持保证金 = (张数*面值/开仓价)*维持保证金率
  // 逐仓
  // 强平条件：仓位保证金 + 浮动盈亏 ≤ 维持保证金 将发生强平事件；
  // 多仓：
  // 强平价格 = （仓位保证金-维持保证金）*开仓价/(张数*面值)+开仓价
  // 空仓：
  // 强平价格= （维持保证金 - 仓位保证金）*开仓价/（张数*面值）+开仓价
  // 全仓
  // 强平条件：余额 + 浮动盈亏 ≤ 维持保证金 将发生强平事件；
  // 多仓：
  // 强平价格 = （余额-维持保证金）*开仓价/(张数*面值)+开仓价
  // 空仓：
  // 强平价格= （维持保证金 - 余额）*开仓价/（张数*面值）+开仓价
  void _mathResult() {
    final symbolM = _symbolM;
    final isUBased = symbolM.isUBased;
    final par = symbolM.contractSize.decimal;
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

    final maintMarginRate = _getMaintainMarginsRate(positionValue: positionValue);
    final maintMargin = positionValue * maintMarginRate;
    final positionMargin = _balanceController.text.decimal;
    final isShowMarginTips = positionMargin < (positionValue | _leverValue);

    var forcePrice = 0.decimal;

    // U本位多仓
    if (isUBased && isLong) {
      forcePrice = ((maintMargin - positionMargin) | (zhang * par)) + openPrice;
    }
    // U本位空仓
    else if (isUBased && !isLong) {
      forcePrice = (-(maintMargin - positionMargin) | (zhang * par)) + openPrice;
    }
    // 币本位多仓
    else if (!isUBased && isLong) {
      forcePrice = (-(maintMargin - positionMargin) * openPrice | (zhang * par)) + openPrice;
    }
    // 币本位空仓
    else if (!isUBased && !isLong) {
      forcePrice = ((maintMargin - positionMargin) * openPrice | (zhang * par)) + openPrice;
    }

    final forcePriceString = forcePrice.toString().toDecimalString(minDigits: maxF, scale: maxF);
    var forcePriceText = isShowRedMaxNominal
        ? "--"
        : forcePrice < 0.decimal
            ? "--"
            : "$forcePriceString $priceUnit";
    if (positionMargin <= 0.decimal) {
      forcePriceText = "--";
    }

    setState(() {
      _forcePriceText = forcePriceText;
      _isShowRedMaxNominal = isShowRedMaxNominal;
      _isShowMarginTips = isShowMarginTips;
    });
  }

  /// 当前杠杆倍数所在档位的维持保证金率
  // Decimal _getMaintainMarginsRate({
  //   required Decimal lever,
  // }) {
  //   final leverList = MSXFuturesDataCenter.getLeverList(coinType: widget.coinType, symbol: _symbolM.symbol);
  //   var list = leverList.where((e) => lever <= e.maxLeverage.decimal).toList();
  //   list.sort((a, b) => Decimal.parse(a.maxNominalValue).compareTo(Decimal.parse(b.maxNominalValue)));
  //   final res = list.isEmpty ? "0" : list.last.maintMarginRate;
  //   return res.decimal;
  // }

  /// 当前持仓价值所在档位的维持保证金率
  Decimal _getMaintainMarginsRate({
    required Decimal positionValue,
  }) {
    final leverList = MSXFuturesDataCenter.getLeverList(coinType: widget.coinType, symbol: _symbolM.symbol);
    var list = leverList.where((e) => positionValue <= e.maxNominalValue.decimal).toList();
    list.sort((a, b) => Decimal.parse(a.maxNominalValue).compareTo(Decimal.parse(b.maxNominalValue)));
    final res = list.isEmpty ? "0" : list.first.maintMarginRate;
    return res.decimal;
  }
}
