
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXFuturesCalculatorLeverSlider extends StatefulWidget {
  const MSXFuturesCalculatorLeverSlider({
    super.key,
    required this.maxLever,
    required this.currentLever,
    required this.leverChanged,
  });

  final int maxLever;
  final int currentLever;

  // 杠杆值变化回调
  final Function(int) leverChanged;

  @override
  State<MSXFuturesCalculatorLeverSlider> createState() =>
      MSX_FuturesCalculatorLeverSliderState();
}

class MSX_FuturesCalculatorLeverSliderState
    extends State<MSXFuturesCalculatorLeverSlider> {
  final _leverController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    _leverController.text = "${widget.currentLever}x";
    return _inpuetWidet();
  }

  @override
  void dispose() {
    _leverController.dispose();
    super.dispose();
  }

  void _updateLeverValue(int leverage) {
    final bounded = leverage.clamp(1, widget.maxLever);
    if (bounded != widget.currentLever) widget.leverChanged(bounded);
  }

  Widget _inpuetWidet() {
    return Column(
      children: [
        Container(
            height: 44,
            padding: const EdgeInsets.only(left: 8, right: 8),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: context.cvColors().bgInput,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                InkWell(
                  onTap: () {
                    //执行减法操作
                    _updateLeverValue(widget.currentLever - 1);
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
                    _updateLeverValue(widget.currentLever + 1);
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
          maxLever: widget.maxLever,
          currentLever: widget.currentLever,
          isShowBubble: true,
          alwaysDisplayBubble: true,
          isInsideText: true,
          textStyle: context.font12().copyWith(color: context.cvColors().textThird),
          valueChanged: _updateLeverValue,
        )
      ],
    );
  }
}
