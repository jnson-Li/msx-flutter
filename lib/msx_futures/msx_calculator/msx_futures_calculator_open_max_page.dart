import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_exact_decimal.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_header_widget.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_helper.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_math_result.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_unit_dialog.dart';

class MSXFuturesCalculatorOpenMaxPage extends ConsumerStatefulWidget {
  const MSXFuturesCalculatorOpenMaxPage({super.key, required this.coinType});
  final MSXKlineMarketType coinType;
  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FuturesCalculatorOpenMaxPageState();
}

class MSX_FuturesCalculatorOpenMaxPageState extends ConsumerState<MSXFuturesCalculatorOpenMaxPage> {
  var _selelctUnit = MSXUnitType.cont;
  late MSXFuturesSymbolModel _symbolM;
  late Decimal _leverValue;
  late Decimal _maxNominal;
  final _openPriceController = TextEditingController();
  final _balanceController = TextEditingController();

  String _amountsText = "";
  String _moneyText = "";

  @override
  void initState() {
    super.initState();
    _symbolM = ref.read(calculatorSymbolMProvider(widget.coinType));
    final initial = calculatorInitialLeverage(ref, widget.coinType, _symbolM.symbol);
    _leverValue = initial.leverage.decimal;
    _maxNominal = initial.maxNominal;
    _balanceController.addListener(() {
      _mathResult();
    });
    _openPriceController.addListener(() {
      _mathResult();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _mathResult();
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(calcSideProvider, (previous, next) {
      _mathResult();
    });
    // 监听单位类型的变化
    ref.listen(futuresStateProvider(type: widget.coinType).select((v) => v.unitType), (previous, next) {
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
                  symbolCallback: (p0) {
                    _symbolM = p0;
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
    return Column(children: [
      calculatorTitleInputWidget(
        context: context,
        title: context.l10n().openPrice,
        unit: _symbolM.priceUnit,
        hintText: context.l10n().futures_enter_open_price,
        controller: _openPriceController,
        maxAccuracy: symbolM.pricePrecision,
      ),
      calculatorTitleInputWidget(
          context: context,
          title: context.l10n().futures_account_balance,
          unit: _symbolM.coinUnit,
          hintText: context.l10n().futures_enter_account_balance,
          maxAccuracy: symbolM.pricePrecision,
          controller: _balanceController),
      // calculatorInputRowWidget(context: context, title: "平仓价格", unit: "USDT", hintText: "价格"),
      // _rowInputItem(title: "合约名称", unit: "BTC"),
    ]);
  }

  Widget _resultBody() {
    final unitSet =
        widget.coinType.isUBased ? [MSXUnitType.cont, MSXUnitType.amount] : [MSXUnitType.cont, MSXUnitType.nominalValue];
    return MSXFuturesCalculatorMathResult(itemList: [
      MSXCalculatorMathResultItem(
        title: context.l10n().futures_open_max,
        value: _amountsText,
        onTapValue: () {
          // 切换可开数量单位
          showCalculatorUnitDialog(
            context: context,
            dialog: MSXCalculatorUnitDialog(
              coinType: widget.coinType,
              symbolM: _symbolM,
              unitSet: unitSet,
              selelctUnit: _selelctUnit,
              onTapUnit: (unit) {
                _selelctUnit = unit;
                _mathResult();
              },
            ),
          );
        },
      ),
      MSXCalculatorMathResultItem(title: context.l10n().futures_open_max, value: _moneyText),
    ]);
  }

  void _mathResult() {
    final symbolM = _symbolM;
    final maxF = symbolM.coinPrecision;
    final par = symbolM.tradeContractSize.decimal;
    final priceUnit = symbolM.priceUnit;
    final amountsUnit = widget.coinType.amountsUnit(ref: ref, unitType: _selelctUnit, symbolModel: _symbolM);
    final amountsMaxF = _selelctUnit == MSXUnitType.cont
        ? 0
        : symbolM.isUBased
            ? (par >= Decimal.one ? 0 : par.scale)
            : symbolM.coinPrecision;
    final openPrice = _openPriceController.text.decimal;
    final balance = _balanceController.text.decimal * _leverValue;

    // if (openPrice <= 0.decimal) return;

    var maxNominal = _maxNominal;
    var zhang = 0.decimal;
    var openMoney = 0.decimal;

    // 账户余额大于当前杠杆最高可持有净头寸时,可开仓金额=当前杠杆最高可持有净头寸
    // 账户余额小于等于当前杠杆最高可持有净头寸时,可开仓金额=账户余额
    if (balance > maxNominal) {
      openMoney = maxNominal;
    } else {
      openMoney = balance;
    }

    if (widget.coinType.isUBased) {
      // 张数=可开金额/(单张价值*开仓价格)
      zhang = openMoney.divideExact(par * openPrice);
    } else {
      // 张数=可开金额*开仓价格单张价值/单张价值
      zhang = (openMoney * openPrice).divideExact(par);
      // 币转U
      openMoney = zhang * par;
    }
    final amount = MSXUnitConverter.getShowAmounts(
      unitType: _selelctUnit,
      isUBased: symbolM.isUBased,
      zhang: zhang.toBigInt(),
      par: par.toString(),
      price: openPrice.toString(),
    );
    final amountsText = amount.decimal.formatString(digits: amountsMaxF);
    final moneyText = openMoney.formatString(digits: maxF);

    setState(() {
      _amountsText = "$amountsText $amountsUnit";
      _moneyText = "$moneyText $priceUnit";
    });
  }
}
