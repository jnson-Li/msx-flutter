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
  String _maxNominalText = ""; // 当前杠杆倍数最高可持有净头寸
  int _lever = 20;

  void _leverChanged(int lever) {
    final leverList = MSXFuturesDataCenter.getLeverList(
        coinType: widget.coinType, symbol: _symbolM.symbol);
    var list =
        leverList.where((e) => lever.decimal <= e.maxLeverage.decimal).toList();
    list.sort((a, b) =>
        Decimal.parse(a.maxLeverage).compareTo(Decimal.parse(b.maxLeverage)));

    final maxNominal = list.firstOrNull?.maxNominalValue.decimal ?? 0.decimal;
    final maxNominalText = maxNominal.toDouble().toDecimalString();
    final coinUnit = _symbolM.coinUnit;
    setState(() {
      _maxNominalText = "$maxNominalText $coinUnit";
    });
    widget.maxNominalCallback?.call(maxNominal);
  }

  @override
  void initState() {
    super.initState();
    _symbolM = ref.read(calculatorSymbolMProvider(widget.coinType));
    Future.delayed(const Duration(microseconds: 200)).then((value) {
      _leverChanged(_lever);
    });
  }

  @override
  Widget build(BuildContext context) {
    return _body();
  }

  Widget _body() {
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
            _leverChanged(_lever);
          },
        ),
        calculatorLongShortWidget(context),
        const SizedBox(height: 16),
        if (widget.isShowLever == true) ...[
          MSXFuturesCalculatorLeverSlider(
            coinType: widget.coinType,
            symbolM: _symbolM,
            leverChanged: (lever) {
              _lever = lever;
              _leverChanged(lever);
              widget.leverCallback.call(lever);
            },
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
                  _maxNominalText,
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
