import 'package:msx/msx_common/msx_string_extension.dart';

import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_widgets/msx_common_textfield_widget.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_header_widget.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_math_result.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_exact_decimal.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXItem {
  String price;
  String quantity;

  MSXItem(this.price, this.quantity);
}

class MSXFuturesCalculatorOpenPricePage extends ConsumerStatefulWidget {
  const MSXFuturesCalculatorOpenPricePage({super.key, required this.coinType});

  final MSXKlineMarketType coinType;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_FuturesCalculatorOpenPricePageState();
}

class MSX_FuturesCalculatorOpenPricePageState
    extends ConsumerState<MSXFuturesCalculatorOpenPricePage> {
  late MSXFuturesSymbolModel _symbolM;

  // Decimal _leverValue = 20.decimal;
  final _amountsController = TextEditingController();
  final _openPriceController = TextEditingController();
  List<MSXItem> _items = [MSXItem('', '')];

  String _avgPriceText = "";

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
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(calcSideProvider, (previous, next) {
      _mathResult();
    });
    // 监听单位类型的变化
    ref.listen(
        futuresStateProvider(type: widget.coinType).select((v) => v.unitType),
        (previous, next) {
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
                  isShowLever: false,
                  symbolCallback: (p0) {
                    _symbolM = p0;
                    _items = [MSXItem('', '')];
                    _mathResult();
                  },
                  leverCallback: (lever) {
                    _mathResult();
                  },
                  maxNominalCallback: (p0) {
                    // _maxNominal = p0;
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
    return Column(
      children: [
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _items.length,
          itemBuilder: (context, index) {
            return _buildRow(index);
          },
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            InkWell(
              onTap: () {
                setState(() {
                  _items.add(MSXItem('', ''));
                });
              },
              child: Row(
                children: [
                  SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxFuturesIconAdd,
                        noDark: true),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    context.l10n().futures_add_position,
                    style: context.font14().copyWith(
                        fontWeight: MSXFontWeightXT.w500,
                        color: context.cvColors().textSuccess),
                  ),
                ],
              ),
            ),
            const Spacer(),
          ],
        )
      ],
    );
  }

  Widget _buildFormHeader({required bool canDelete}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            '${context.l10n().openPrice}(${_symbolM.priceUnit})',
            style: context.font12().copyWith(
                fontWeight: MSXFontWeightXT.w400,
                color: context.cvColors().textThird),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            context
                .l10n()
                .spot_quantity_with_currency
                .format([_symbolM.baseCoin.toUpperCase()]),
            style: context.font12().copyWith(
                fontWeight: MSXFontWeightXT.w400,
                color: context.cvColors().textThird),
          ),
        ),
        if (canDelete) const SizedBox(width: 33),
      ],
    );
  }

  Widget _buildRow(int index) {
    // 单仓位时，表头和输入框都收回删除按钮占用的空间。
    final canDelete = _items.length > 1;
    return Column(
      children: [
        const SizedBox(height: 20),
        _buildFormHeader(canDelete: canDelete),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                  _items[index].price, _symbolM.pricePrecision, (value) {
                _items[index].price = value;
                _mathResult();
              }),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildTextField(
                  _items[index].quantity, _symbolM.baseCoinPrecision, (value) {
                _items[index].quantity = value;
                _mathResult();
              }),
            ),
            if (canDelete)
              InkWell(
                onTap: () {
                  if (_items.length <= 1) return;
                  _items.removeAt(index);
                  _mathResult();
                },
                child: SizedBox(
                  width: 33,
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxFuturesIconDelete,
                        noDark: true),
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textThird, BlendMode.srcIn),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildTextField(
      String value, int maxAccuracy, ValueChanged<String> onChanged) {
    final controller = TextEditingController(text: value);
    controller.selection = TextSelection.fromPosition(
        TextPosition(offset: controller.text.length));
    return MSXCommonTextfieldWidget(
      height: 40,
      backgroundColor: context.cvColors().bgInput,
      controller: controller,
      onChanged: onChanged,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        MSXNumberTextInputFormatter(
          decimalSeparator: MSXAppInfoManager().decimalSeparator(),
          groupSeparator: MSXAppInfoManager().groupSeparator(),
          decimalDigits: maxAccuracy,
        ),
      ],
      textStyle: context.font14().copyWith(
          fontWeight: MSXFontWeightXT.w500, color: context.cvColors().textFirst),
      hintText: '0.0',
      hintStyle: context.font14().copyWith(
          fontWeight: MSXFontWeightXT.w500,
          color: context.cvColors().textThird),
    );
  }

  Widget _resultBody() {
    return MSXFuturesCalculatorMathResult(itemList: [
      MSXCalculatorMathResultItem(
          title: context.l10n().jc_entry_price, value: _avgPriceText),
    ]);
  }

  void _mathResult() {
    final symbolM = _symbolM;
    final maxF = symbolM.pricePrecision;
    final priceUnit = symbolM.priceUnit;

    var sumMoney = 0.decimal;
    var sumAmounts = 0.decimal;
    for (var item in _items) {
      sumMoney += (item.price.decimal * item.quantity.decimal);
      sumAmounts += item.quantity.decimal;
    }

    final avgPrice = sumMoney.divideExact(sumAmounts);
    final avgPriceText = avgPrice.formatString(digits: maxF);

    setState(() {
      _avgPriceText = "$avgPriceText $priceUnit";
    });
  }
}
