import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder.dart';

import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_widgets/msx_common_textfield_widget.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_exact_decimal.dart';

const calculatorDefaultLeverage = 20;

ProviderListenable<List<MSXFuturesLeverageModel>> calculatorLeverageBrackets(
    MSXKlineMarketType market, String symbol) {
  return futuresStateProvider(type: market).select((state) {
    final entry = state.allLeverList.firstWhereOrNull((e) => e.symbol == symbol);
    return entry?.leverageBrackets ?? const <MSXFuturesLeverageModel>[];
  });
}

int calculatorMaxLeverage(List<MSXFuturesLeverageModel> brackets) {
  final maxLeverage = brackets
      .map((tier) => Decimal.tryParse(tier.maxLeverage) ?? Decimal.zero)
      .fold<Decimal>(Decimal.zero, MSXDecimalEx.max);
  return maxLeverage >= Decimal.one ? maxLeverage.toBigInt().toInt() : 75;
}

Decimal calculatorMaxNominal(
    List<MSXFuturesLeverageModel> brackets, int leverage) {
  final tier = brackets
      .where((tier) => tier.maxLeverage.decimal >= leverage.decimal)
      .sortedBy((tier) => tier.maxLeverage.decimal)
      .firstOrNull;
  return tier?.maxNominalValue.decimal ?? Decimal.zero;
}

class CalculatorInitialLeverage {
  const CalculatorInitialLeverage(this.leverage, this.maxNominal);

  final int leverage;
  final Decimal maxNominal;
}

CalculatorInitialLeverage calculatorInitialLeverage(
    WidgetRef ref, MSXKlineMarketType market, String symbol) {
  final brackets = ref.read(calculatorLeverageBrackets(market, symbol));
  final leverage =
      calculatorDefaultLeverage.clamp(1, calculatorMaxLeverage(brackets));
  return CalculatorInitialLeverage(
      leverage, calculatorMaxNominal(brackets, leverage));
}

/// 做多&做空
Widget calculatorLongShortWidget(BuildContext context) {
  final WidgetRef ref = context as WidgetRef;
  final side = ref.watch(calcSideProvider);

  const double height = 36;
  const double radius = 8;

  final bool isLong = side == MSXLongShortDirection.LONG;

  return Container(
    height: height,
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      color: context.cvColors().bgSecond,
      borderRadius: BorderRadius.circular(radius),
    ),
    child: Row(
      children: [
        // Long
        Expanded(
          child: GestureDetector(
            onTap: () {
              ref.read(calcSideProvider.notifier).state =
                  MSXLongShortDirection.LONG;
            },
            child: Container(
              decoration: BoxDecoration(
                color:
                    isLong ? context.cvColors().positive : Colors.transparent,
                borderRadius: BorderRadius.circular(radius),
              ),
              alignment: Alignment.center,
              child: Text(
                context.l10n().jc_make_long,
                style: context.font14().copyWith(
                      color: isLong
                          ? context.cvColors().white
                          : context.cvColors().textThird,
                      fontWeight: MSXFontWeightXT.w500,
                    ),
              ),
            ),
          ),
        ),

        // Short
        Expanded(
          child: GestureDetector(
            onTap: () {
              ref.read(calcSideProvider.notifier).state =
                  MSXLongShortDirection.SHORT;
            },
            child: Container(
              decoration: BoxDecoration(
                color:
                    !isLong ? context.cvColors().positive : Colors.transparent,
                borderRadius: BorderRadius.circular(radius),
              ),
              alignment: Alignment.center,
              child: Text(
                context.l10n().jc_make_short,
                style: context.font14().copyWith(
                      color: !isLong
                          ? context.cvColors().white
                          : context.cvColors().textThird,
                      fontWeight: MSXFontWeightXT.w500,
                    ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

Widget calculatorSliderWidget({
  required BuildContext context,
  required Decimal leverValue,
  required Function(int) valueChanged,
}) {
  return Stack(
    children: [
      Container(
        height: 50,
        margin: const EdgeInsets.only(top: 16),
        child: Row(
          children: [
            SizedBox(
              width: 100,
              child: Text(
                context.l10n().wallet_lever,
                style: context
                    .h3()
                    .copyWith(color: context.cvColors().textFirst),
              ),
            ),
            Expanded(
              child: MSXJCDiamondNodeSlisder(
                value: (leverValue / 100.decimal).toDouble(),
                bubbleUnit: "X",
                isShowBubble: false,
                width: MediaQuery.of(context).size.width - 32 - 100,
                valueChanged: valueChanged,
              ),
            ),
          ],
        ),
      ),
      Row(
        children: [
          const SizedBox(width: 100),
          Expanded(
            child: Center(
              child: Container(
                margin: const EdgeInsets.only(top: 4),
                color: context.cvColors().mainA10,
                padding: const EdgeInsets.fromLTRB(16, 1, 16, 1),
                child: Text(
                  "${leverValue}X",
                  style:
                      TextStyle(color: context.cvColors().main, fontSize: 15),
                ),
              ),
            ),
          ),
        ],
      ),
    ],
  );
}

Widget calculatorInputRowWidget({
  required BuildContext context,
  required String title,
  required String unit,
  TextEditingController? controller,
  String? hintText,
  bool? isShowUnitArrow,
  Function()? onTapUnit,
}) {
  final border = OutlineInputBorder(
      borderSide: BorderSide(color: context.cvColors().blackWhiteA8, width: 1));
  return Row(
    children: [
      Container(
        width: 100,
        height: 50,
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: context.h3().copyWith(color: context.cvColors().textFirst),
        ),
      ),
      Expanded(
        child: SizedBox(
          height: 40,
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.left,
            textAlignVertical: TextAlignVertical.bottom,
            decoration: InputDecoration(
              alignLabelWithHint: true,
              hintText: hintText,
              hintStyle:
                  context.h3().copyWith(color: context.cvColors().textPrompt),
              suffixIcon: InkWell(
                onTap: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  onTapUnit?.call();
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Align(
                      widthFactor: 1,
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: EdgeInsets.only(
                            right: isShowUnitArrow == true ? 0 : 8),
                        child: Text(
                          unit,
                          style: context
                              .h3()
                              .copyWith(color: context.cvColors().textFirst),
                        ),
                      ),
                    ),
                    Visibility(
                      visible: isShowUnitArrow ?? false,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 5, right: 10),
                        child: Image.asset(
                          MsximageAsset.assetWebpMsxIconsFuturesInfoArrowDropDown,
                          color: context.cvColors().blackWhite,
                          width: 8,
                          height: 4,
                        ),
                      ),
                    )
                  ],
                ),
              ),
              border: border,
              enabledBorder: border,
              focusedBorder: border,
              disabledBorder: border,
            ),
          ),
        ),
      ),
    ],
  );
}

Widget calculatorTitleInputWidget({
  required BuildContext context,
  required String title,
  required String unit,
  TextEditingController? controller,
  String? hintText,
  bool? isShowUnitArrow,
  int maxAccuracy = 8,
  Function()? onTapUnit,
}) {
  return Column(
    children: [
      const SizedBox(height: 12),
      MSXCommonTextfieldWidget(
        height: 46,
        // 与下单面板共用输入背景，避免通用输入框默认 bgThird 在暗色主题中过亮。
        backgroundColor: context.cvColors().bgInput,
        controller: controller,
        borderRadius: BorderRadius.circular(MSXUIConstants.px_8),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          MSXNumberTextInputFormatter(
            decimalSeparator: MSXAppInfoManager().decimalSeparator(),
            groupSeparator: MSXAppInfoManager().groupSeparator(),
            decimalDigits: maxAccuracy,
          ),
        ],
        textStyle: context.font16().copyWith(
            fontWeight: MSXFontWeightXT.w500,
            color: context.cvColors().textFirst),
        hintText: title,
        hintStyle: context.font14().copyWith(
            fontWeight: MSXFontWeightXT.w500,
            color: context.cvColors().textThird),
        isShowSuffixIcon: isShowUnitArrow ?? false,
        suffixText: unit,
        suffixStyle: context.font14().copyWith(
            fontWeight: MSXFontWeightXT.w500,
            color: context.cvColors().textFirst),
        suffixCallBack: () {
          FocusManager.instance.primaryFocus?.unfocus();
          onTapUnit?.call();
        },
      ),
    ],
  );
}

// 当前持仓价值
Decimal getCalculatorPositionValue({
  required bool isUBased,
  required Decimal zhang,
  required Decimal par,
  required Decimal price,
}) {
  if (isUBased) {
    return zhang * par * price;
  }
  return (zhang * par).divideExact(price);
}
