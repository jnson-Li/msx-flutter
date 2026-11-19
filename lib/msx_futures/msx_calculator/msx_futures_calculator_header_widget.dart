import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_helper.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_lever_slider.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_margin_type.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_select_symbol.dart';

final calculatorSymbolMProvider =
    StateProvider.family<MSXFuturesSymbolModel, MSXKlineMarketType>((ref, coinType) {
  return ref
      .read(futuresStateProvider(type: coinType).select((v) => v.symbolM));
});

class MSXFuturesCalculatorHeaderWidget extends ConsumerStatefulWidget {
  const MSXFuturesCalculatorHeaderWidget({
    super.key,
    required this.coinType,
    this.isShowRedMaxNominal,
    this.isShowLever = true,
    this.isShowPositionType = false,
    required this.symbolCallback,
    required this.leverCallback,
    this.maxNominalCallback,
  });

  // 市场类型
  final MSXKlineMarketType coinType;

  // 是否显示红色最高可持有净头寸
  final bool? isShowRedMaxNominal;

  // 是否显示杠杆
  final bool? isShowLever;

  // 是否显示仓位模式
  final bool? isShowPositionType;

  // 点击交易对
  final Function(MSXFuturesSymbolModel) symbolCallback;

  // 杠杆值变化回调
  final Function(int) leverCallback;

  // 最高可持有净头寸
  final Function(Decimal)? maxNominalCallback;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_FuturesCalculatorHeaderWidgetState();
}

class MSX_FuturesCalculatorHeaderWidgetState
    extends ConsumerState<MSXFuturesCalculatorHeaderWidget> {
  late MSXFuturesSymbolModel _symbolM;
  var _leverType = MSXLeverageType.ISOLATED;
  late int _lever;

  void _leverChanged(int requested, List<MSXFuturesLeverageModel> brackets) {
    final lever = requested.clamp(1, calculatorMaxLeverage(brackets));
    setState(() {
      _lever = lever;
    });
    // 页面重算前先同步新杠杆对应的净头寸上限。
    widget.maxNominalCallback?.call(calculatorMaxNominal(brackets, lever));
    widget.leverCallback(lever);
  }

  @override
  void initState() {
    super.initState();
    _symbolM = ref.read(calculatorSymbolMProvider(widget.coinType));
    _lever =
        calculatorInitialLeverage(ref, widget.coinType, _symbolM.symbol).leverage;
  }

  @override
  Widget build(BuildContext context) {
    return _body();
  }

  Widget _body() {
    final bracketsProvider =
        calculatorLeverageBrackets(widget.coinType, _symbolM.symbol);
    final brackets = widget.isShowLever == true
        ? ref.watch(bracketsProvider)
        : const <MSXFuturesLeverageModel>[];
    if (widget.isShowLever == true) {
      ref.listen(bracketsProvider, (_, next) => _leverChanged(_lever, next));
    }
    final maxNominal = calculatorMaxNominal(brackets, _lever);
    final maxNominalText = maxNominal.toString().toDecimalString();
    final maxColor = widget.isShowRedMaxNominal == true
        ? context.cvColors().red
        : context.cvColors().textThird;
    return Column(
      children: [
        _symbolNameWidget(
          symbolM: _symbolM,
          onTapSymbol: (p0) {
            setState(() {
              _symbolM = p0;
            });
            ref
                .read(calculatorSymbolMProvider(widget.coinType).notifier)
                .update((state) => p0);
            widget.symbolCallback.call(p0);
            if (widget.isShowLever == true) {
              final nextBrackets =
                  ref.read(calculatorLeverageBrackets(widget.coinType, p0.symbol));
              _leverChanged(_lever, nextBrackets);
            }
          },
        ),
        calculatorLongShortWidget(context),
        const SizedBox(height: 16),
        if (widget.isShowLever == true) ...[
          MSXFuturesCalculatorLeverSlider(
            maxLever: calculatorMaxLeverage(brackets),
            currentLever: _lever,
            leverChanged: (lever) => _leverChanged(lever, brackets),
          ),
          const SizedBox(height: 24),
          SizedBox(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    context.l10n().futures_curren_lever_max,
                    style: context.font12().copyWith(
                        fontWeight: MSXFontWeightXT.w400, color: maxColor),
                  ),
                ),
                Text(
                  "$maxNominalText ${_symbolM.coinUnit}",
                  style: context.font12().copyWith(
                        fontWeight: MSXFontWeightXT.w500,
                        color: maxColor,
                      ),
                ),
              ],
            ),
          ),
        ]
      ],
    );
  }

  Widget _symbolNameWidget({
    required MSXFuturesSymbolModel symbolM,
    required Function(MSXFuturesSymbolModel) onTapSymbol,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 16, bottom: 16),
      child: InkWell(
        onTap: () {
          // 切换合约交易对
          showCalculatorSelectSymbolDialog(
            context,
            dialog: MSXCalculatorSelectSymbolDialog(
              coinType: widget.coinType,
              onTapSymbol: onTapSymbol,
            ),
          );
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              children: [
                Text(
                  symbolM.marketNameShow() ?? "",
                  style: context.font18().copyWith(
                      fontWeight: MSXFontWeightXT.w500,
                      color: context.cvColors().textFirst),
                ),
                const SizedBox(width: 6),
                Container(
                  height: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: const BorderRadius.all(
                      Radius.circular(2.0),
                    ),
                  ),
                  child: Text(
                    symbolM.showType(context),
                    style: context.font12().copyWith(
                        fontWeight: MSXFontWeightXT.w500,
                        color: context.cvColors().textFirst),
                  ),
                ),
                const SizedBox(width: 4),
                SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsIconArrowDown, noDark: true),
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst, BlendMode.srcIn),
                ),
              ],
            ),
            if (widget.isShowPositionType == true) _positionTypeWidget(),
          ],
        ),
      ),
    );
  }

  Widget _positionTypeWidget() {
    String leverTypeText = _leverType == MSXLeverageType.ISOLATED
        ? context.l10n().futures_isolated
        : context.l10n().full_warehouse;
    return Container(
        // decoration: BoxDecoration(
        //     color: context.cvColors().bgThird,
        //     borderRadius: const BorderRadius.all(Radius.circular(4.0))),
        padding: const EdgeInsets.all(8),
        child: InkWell(
          onTap: () {
            showCalculatorMarginTypeDialog(
              context,
              dialog: MSXCalculatorMarginTypeDialog(
                leverType: _leverType,
                onTap: (p0) {
                  setState(() {
                    _leverType = p0;
                  });
                },
              ),
            );
          },
          child: Row(
            children: [
              Text(
                leverTypeText,
                style: context.font14().copyWith(
                    fontWeight: MSXFontWeightXT.w500,
                    color: context.cvColors().textFirst),
              ),
              const SizedBox(width: 8),
              SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxIconsIconArrowDown, noDark: true),
                colorFilter: ColorFilter.mode(
                    context.cvColors().iconFillColor, BlendMode.srcIn),
              ),
            ],
          ),
        ));
  }
}
