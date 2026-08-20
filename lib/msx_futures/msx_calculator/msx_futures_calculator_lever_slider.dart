import 'package:msx/msx_common/msx_common_export.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXFuturesCalculatorLeverSlider extends ConsumerStatefulWidget {
  const MSXFuturesCalculatorLeverSlider({
    super.key,
    required this.coinType,
    this.symbolM,
    required this.leverChanged,
  });

  final MSXKlineMarketType coinType;
  final MSXFuturesSymbolModel? symbolM;

  // 杠杆值变化回调
  final Function(int) leverChanged;

  @override
  ConsumerState<MSXFuturesCalculatorLeverSlider> createState() =>
      MSX_FuturesCalculatorLeverSliderState();
}

class MSX_FuturesCalculatorLeverSliderState
    extends ConsumerState<MSXFuturesCalculatorLeverSlider> {
  late MSXFuturesSymbolModel _symbolM;
  Decimal _leverValue = 20.decimal;

  int _maxLever = 75;
  final _leverController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _symbolM = ref.read(futuresStateProvider(type: widget.coinType)).symbolM;
    _handleMaxLever();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.symbolM != null && widget.symbolM != _symbolM) {
      _symbolM = widget.symbolM!;
      _handleMaxLever();
    }
    _leverController.text = "${_leverValue}x";
    return _inpuetWidet();
  }

  // 最大杠杆倍数
  void _handleMaxLever() {
    final leverList = MSXFuturesDataCenter.getLeverList(
        coinType: widget.coinType, symbol: _symbolM.symbol);
    if (leverList.isEmpty) {
      // _maxLever = symbolM.initLeverage.decimal;
      return;
    }
    // 最大杠杆倍数
    final maxLever =
        leverList.map((e) => e.maxLeverage.decimal.toDouble()).toList().max;
    if (maxLever > 0) {
      _maxLever = maxLever.toInt();
    }
  }

  void _updateLeverValue({required Decimal lever}) {
    final minLever = 1.decimal;
    final maxLever = _maxLever.decimal;
    Decimal res = lever;
    if (lever < minLever) {
      res = minLever;
    } else if (lever > maxLever) {
      res = maxLever;
    }
    setState(() {
      _leverValue = res;
      _leverController.text = "${_leverValue}x";
    });
    widget.leverChanged.call(res.toBigInt().toInt());
  }

  Widget _inpuetWidet() {
    return Column(
      children: [
        Container(
            height: 44,
            padding: const EdgeInsets.only(left: 8, right: 8),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: context.cvColors().bgThird,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                InkWell(
                  onTap: () {
                    //执行减法操作
                    _updateLeverValue(lever: _leverValue - 1.decimal);
                  },
                  child: Container(
                    width: 26,
                    height: 26,
                    child: Center(
                      child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxFuturesIconCalculatorPlus,
                            noDark: true),
                        colorFilter: ColorFilter.mode(
                            context.cvColors().iconFillColor, BlendMode.srcIn),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                VerticalDivider(
                  width: 2,
                  thickness: 0.8,
                  color: context.cvColors().divideFirstLine,
                  indent: 12,
                  endIndent: 12,
                ),
                Expanded(
                    child: TextField(
                  controller: _leverController,
                  enabled: false,
                  textAlign: TextAlign.center,
                  style: context.font18().copyWith(
                      fontWeight: FontWeight.w500,
                      color: context.cvColors().textSecond),
                  scrollPadding: EdgeInsets.zero,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  minLines: 1,
                  decoration: const InputDecoration(
                    // hintText: context.l10n().input_money,
                    // hintStyle: context.h8().copyWith(color: context.cvColors().textPrompt),
                    isCollapsed: true,
                    border: InputBorder.none,
                  ),
                  inputFormatters: [
                    MSXNumberTextInputFormatter(decimalDigits: 0),
                  ],
                  onChanged: (text) {
                    // _textFieldOnChanged(text);
                  },
                )),
                VerticalDivider(
                  width: 2,
                  thickness: 0.8,
                  color: context.cvColors().divideFirstLine,
                  indent: 12,
                  endIndent: 12,
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    //执行加法操作
                    _updateLeverValue(lever: _leverValue + 1.decimal);
                  },
                  child: Container(
                    width: 26,
                    height: 26,
                    child: Center(
                      child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxFuturesIconCalculatorMinus,
                            noDark: true),
                        colorFilter: ColorFilter.mode(
                            context.cvColors().iconFillColor, BlendMode.srcIn),
                      ),
                    ),
                  ),
                ),
              ],
            )),
        MSXFuturesLeverSliderWidget(
          sliderHeight: 60,
          maxLever: _maxLever,
          currentLever: _leverValue.toBigInt().toInt(),
          isShowBubble: true,
          alwaysDisplayBubble: true,
          isInsideText: true,
          textStyle: context.font12().copyWith(color: context.cvColors().textThird),
          valueChanged: (lever) {
            _updateLeverValue(lever: lever.decimal);
          },
        )
      ],
    );
  }
}
