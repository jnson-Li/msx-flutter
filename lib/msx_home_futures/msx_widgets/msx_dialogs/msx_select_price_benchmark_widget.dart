import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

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

  @override
  Widget build(BuildContext context) {
    ref.listen(
        futuresStateProvider(type: widget.coinType)
            .select((v) => v.allPositionList), (previous, next) {
      setState(() {
        _positionModel = next.firstWhereOrNull((element) =>
            element.symbol == widget.positionModel.symbol &&
            widget.positionModel.positionSide == element.positionSide);
      });
    });
    return _getBody();
  }

  Widget _getBody() {
    // 历史收益字段可能尚未下发，不能用 double.parse 使整个弹层构建失败。
    final realizedProfit = Decimal.tryParse(_positionModel?.realizedProfit ?? '');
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
                // 首帧直接使用当前快照计算，只监听本仓位的价格及配置变化。
                // 依据合约结算方式选精度，RWA 与普通 U 本位共用规则；缺数据保持未知。
                final symbolKey = widget.positionModel.symbol;
                final provider = futuresStateProvider(type: _coinType);
                ref.watch(provider.select(
                    (v) => v.latestTradeOrTickerPriceFor(symbolKey)));
                ref.watch(provider.select((v) => v.allMarkPriceMap[symbolKey]?.p));
                ref.watch(provider.select((v) => v.allSymbolList));
                final symbol = _symbolModel;
                final position = _positionModel;
                final price = Decimal.tryParse(MSXFuturesDataCenter.getMathPrice(
                    coinType: _coinType,
                    symbol: symbolKey,
                    priceType: _jCCoinSelectedPrice));
                final entry = Decimal.tryParse(position?.entryPrice ?? '');
                final size = Decimal.tryParse(position?.positionSize ?? '');
                Decimal? pnl;
                if (position != null &&
                    symbol.symbol.isNotEmpty &&
                    symbol.contractSize > 0 &&
                    price != null && price > Decimal.zero &&
                    entry != null && entry > Decimal.zero &&
                    size != null && size > Decimal.zero) {
                  pnl = Decimal.tryParse(MSXFuturesPositionMath(
                    coinType: _coinType,
                    position: position,
                    symbolM: symbol,
                  ).mathFloatProfit(
                    isMathOwn: true,
                    priceType: _jCCoinSelectedPrice,
                  ));
                }
                final value = pnl == null
                    ? '--'
                    : '${pnl < Decimal.zero ? '' : '+'}${pnl.toString().toDecimalString(
                        minDigits: symbol.coinPrecision,
                        scale: symbol.coinPrecision,
                      )}';
                final color = pnl == null || pnl == Decimal.zero
                    ? context.cvColors().textFirst
                    : pnl < Decimal.zero
                        ? context.cvColors().negative
                        : context.cvColors().positive;
                return _getTextItem(
                    title: context.l10n().flutter_wallet_unrealized_profit_loss,
                    value: '$value ${symbol.coinUnit}',
                    valueColor: color);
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
                    '${realizedProfit?.toString() ?? '--'} ${_symbolModel.coinUnit}',
                valueColor:
                    realizedProfit == null || realizedProfit == Decimal.zero
                        ? context.cvColors().textFirst
                        : realizedProfit > Decimal.zero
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
            MSXCommonButton(
              context.l10n().confirm,
              btnStyle: MSXCommonButtonStyle.black,
              height: 48,
              borderRadius: 24,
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
