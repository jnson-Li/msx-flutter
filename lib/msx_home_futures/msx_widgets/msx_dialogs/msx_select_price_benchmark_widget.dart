import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_primary_button.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

//选择价格基准 弹窗内的自定义view
class MSXSelectPriceBenchmarkWidget extends ConsumerStatefulWidget {
  const MSXSelectPriceBenchmarkWidget({
    super.key,
    required this.jCCoinSelectedPrice,
    required this.onChange,
    required this.coinType,
    required this.positionModel,
  });

  final MSXJCCoinSelectedPrice jCCoinSelectedPrice;

  final ValueChanged<MSXJCCoinSelectedPrice> onChange;

  ///
  final MSXKlineMarketType coinType;

  /// 持仓列表的数据
  final MSXFuturesPositionModel positionModel;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_SelectPriceBenchmarkWidgetState();
}

class MSX_SelectPriceBenchmarkWidgetState
    extends ConsumerState<MSXSelectPriceBenchmarkWidget> {
  MSXJCCoinSelectedPrice _jCCoinSelectedPrice = MSXJCCoinSelectedPrice.NEW;

  MSXKlineMarketType get _coinType => widget.coinType;

  final _floatMarginsProvider =
      StateProvider((ref) => "0".decimal.formatString(digits: 2));

  ///
  final _floatMarginsColorProvider = StateProvider<Color?>((ref) => null);

  MSXFuturesSymbolModel get _symbolModel {
    return MSXFuturesDataCenter.getSymbolModel(
        coinType: _coinType, symbol: widget.positionModel.symbol);
  }

  MSXFuturesPositionModel? _positionModel;

  @override
  void initState() {
    super.initState();
    _positionModel = widget.positionModel;
    _jCCoinSelectedPrice = widget.jCCoinSelectedPrice;
  }

  /// 更新预计盈亏的值和颜色
  void _updateFloatMargins() {
    if (_positionModel != null) {
      final floatRealised =
          MSXFuturesPositionMath(coinType: _coinType, position: _positionModel!)
              .mathFloatProfit(isMathOwn: true)
              .toDouble();
      final pnlValueColor = floatRealised == 0
          ? context.cvColors().textFirst
          : floatRealised < 0
              ? context.cvColors().negative
              : context.cvColors().positive;

      /// 运算符
      final operator = floatRealised < 0 ? "" : "+";
      String value = "--";
      if (_coinType == MSXKlineMarketType.uType ||
          _coinType == MSXKlineMarketType.simUType ||
          _coinType == MSXKlineMarketType.forceType ||
          _coinType == MSXKlineMarketType.deUType) {
        late int maxF = _symbolModel.quoteCoinDisplayPrecision;
        value = floatRealised
            .toString()
            .toDecimalString(minDigits: maxF, scale: maxF)!;
      } else if (_coinType == MSXKlineMarketType.cType ||
          _coinType == MSXKlineMarketType.simCType ||
          _coinType == MSXKlineMarketType.deCType) {
        late int maxF = _symbolModel.baseCoinDisplayPrecision;
        value = floatRealised
            .toString()
            .toDecimalString(minDigits: maxF, scale: maxF)!;
      }

      ref
          .read(_floatMarginsProvider.notifier)
          .update((state) => '$operator$value');
      ref
          .read(_floatMarginsColorProvider.notifier)
          .update((state) => pnlValueColor);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
        futuresStateProvider(type: widget.coinType)
            .select((v) => v.allPositionList), (previous, next) {
      setState(() {
        _positionModel = next.firstWhereOrNull((element) =>
            element.symbol == _positionModel?.symbol &&
            _positionModel?.positionSide == element.positionSide);
      });
    });
    ref.listen(
        futuresStateProvider(type: _coinType)
            .select((v) => v.allCoinTickersMap), (previous, next) {
      _updateFloatMargins();
    });
    ref.listen(
        futuresStateProvider(type: _coinType).select((v) => v.allMarkPriceMap),
        (previous, next) {
      _updateFloatMargins();
    });
    return _getBody();
  }

  Widget _getBody() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            const SizedBox(
              height: 16,
            ),
            Container(
              height: 34,
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.max,
                children: [
                  _getItem(
                      isSelected:
                          _jCCoinSelectedPrice == MSXJCCoinSelectedPrice.NEW,
                      jCCoinSelectedPrice: MSXJCCoinSelectedPrice.NEW),
                  const SizedBox(width: 8),
                  _getItem(
                      isSelected:
                          _jCCoinSelectedPrice == MSXJCCoinSelectedPrice.MARK,
                      jCCoinSelectedPrice: MSXJCCoinSelectedPrice.MARK),
                ],
              ),
            ),
            const SizedBox(height: 16),

            /// 预计盈亏
            Consumer(
              builder: (context, ref, child) {
                final floatMargins = ref.watch(_floatMarginsProvider);
                final floatMarginsColor = ref.watch(_floatMarginsColorProvider);
                return _getTextItem(
                    title: context.l10n().flutter_wallet_unrealized_profit_loss,
                    value: "$floatMargins ${_symbolModel.coinUnit}",
                    valueColor:
                        floatMarginsColor ?? context.cvColors().textFirst);
              },
            ),
            const SizedBox(height: 12),
            Text(
              _jCCoinSelectedPrice == MSXJCCoinSelectedPrice.NEW
                  ? context.l10n().breakeven_price_tips_last_price
                  : context.l10n().breakeven_price_tips,
              style: context
                  .cvColors()
                  .textSecond
                  .s12W400
                  .copyWith(height: 1.3),
            ),

            const SizedBox(height: 16),
            _getTextItem(
                title: context.l10n().realized_pl,
                value:
                    '${_positionModel?.realizedProfit} ${_symbolModel.coinUnit}',
                valueColor:
                    (_positionModel?.realizedProfit.toDouble() ?? 0) == 0
                        ? context.cvColors().textFirst
                        : (_positionModel?.realizedProfit.toDouble() ?? 0) > 0
                            ? context.cvColors().positive
                            : context.cvColors().negative),
            const SizedBox(
              height: 16,
            ),
            _getTextItem2(
              title: context.l10n().futures_close_pnl_label,
              value:
                  '${_positionModel?.closeProfit ?? ''} ${_symbolModel.coinUnit}',
            ),
            const SizedBox(height: 4),
            _getTextItem2(
                title: context.l10n().futures_trading_fee,
                value:
                    '${_positionModel?.totalFee ?? ''} ${_symbolModel.coinUnit}'),
            const SizedBox(height: 4),
            _getTextItem2(
              title: context.l10n().funding_fee,
              value:
                  '${_positionModel?.totalFundFee ?? ''} ${_symbolModel.coinUnit}',
            ),
            const SizedBox(
              height: 32,
            ),
            MSXPrimaryButton(
              name: context.l10n().confirm,
              onTap: () {
                context.popHybrid();
                widget.onChange(_jCCoinSelectedPrice);
              },
            ),
            SizedBox(
              height: kJCScreenUtil.sheetBottomPadding,
            ),
          ],
        ),
      ),
    );
  }

  Widget _getTextItem(
      {required String title,
      required String value,
      required Color valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: context.cvColors().textFirst.s14W600),
        Text(value, style: valueColor.s14W600),
      ],
    );
  }

  Widget _getTextItem2({
    required String title,
    required String value,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: context.cvColors().textThird.s12W400),
        Text(value, style: context.cvColors().textFirst.s12W600),
      ],
    );
  }

  Widget _getItem(
      {required bool isSelected,
      required MSXJCCoinSelectedPrice jCCoinSelectedPrice}) {
    return Flexible(
      flex: 1,
      child: InkWell(
        onTap: () {
          setState(() {
            _jCCoinSelectedPrice = jCCoinSelectedPrice;
          });
        },
        child: Container(
          height: 34,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: isSelected
                  ? context.cvColors().borderInput
                  : context.cvColors().borderSubtle,
              width: 1,
            ),
          ),
          child: Stack(
            children: [
              // 原有的 Container 内容
              Center(
                child: Text(
                  jCCoinSelectedPrice.title(context),
                  style: (isSelected
                          ? context.cvColors().textFirst
                          : context.cvColors().textFirst)
                      .s14W500,
                ),
              ),
              if (isSelected)
                Positioned(
                  right: 0,
                  top: 0,
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxFuturesSelectPriceBasis),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
