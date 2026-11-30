import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// 总盈亏金额沿用持仓收益额的展示规则：正数补“+”，零保持默认格式。
String formatTotalPnlValue(Decimal value) {
  if (value == Decimal.zero) return '0 USDT';
  final formatted = value.toString().toDecimalString(minDigits: 2, scale: 2) ?? '0.00';
  return '${value > Decimal.zero ? '+' : ''}$formatted USDT';
}

bool shouldShowTotalPnl(int activePositionCount) => activePositionCount > 0;

class MSXPositionsTotalPnlWidget extends ConsumerStatefulWidget {
  const MSXPositionsTotalPnlWidget({
    super.key,
    required this.coinType,
    // required this.pList
  });
  // 币种
  final MSXKlineMarketType coinType;
  // final List<MSXFuturesPositionModel> pList;
  @override
  ConsumerState<MSXPositionsTotalPnlWidget> createState() => MSX_PositionsTotalPnlWidgetState();
}

class MSX_PositionsTotalPnlWidgetState extends ConsumerState<MSXPositionsTotalPnlWidget> {
  // 币种
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  List<MSXFuturesPositionModel> pList = [];
  // 持仓列表total pnl
  String _totalPnl = "0 USDT";
  Color? _totalPnlColor;

  @override
  void initState() {
    super.initState();

    /// 获取持仓列表
    pList =
        ref.read(futuresStateProvider(type: _coinType).select((value) => value.allPositionList));
    // _updateTotalPnl(widget.pList);
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 盈亏汇总栏：细边框包裹图标、标题和实时金额，沿用主题颜色兼容暗色模式。
    return Container(
      height: 32,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: context.cvColors().borderStrong,
          width: 0.5, // 边框宽度
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Row(
                children: [
                  SvgPicture.asset(
                    'assets/images/icon/futures_total_pnl.svg',
                    width: 16,
                    height: 16,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst, BlendMode.srcIn),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      context.l10n().futures_total_profit_loss,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 14,
                          color: context.cvColors().textFirst,
                          fontWeight: MSXFontWeightXT.medium),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints:
                  BoxConstraints(maxWidth: constraints.maxWidth * 0.45),
              child: _totalPnlValueText(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _totalPnlValueText() {
    return Consumer(builder: (context, ref, child) {
      final priceType = ref.watch(priceTypeProvider);
      final peer = _coinType.unifiedFuturesPeer;
      for (final market in [_coinType, if (peer != null) peer]) {
        final provider = futuresStateProvider(type: market);
        ref.watch(provider.select((state) {
          switch (priceType) {
            case MSXJCCoinSelectedPrice.MARK:
              return state.allMarkPriceMap;
            case MSXJCCoinSelectedPrice.INDEX:
              return state.allIndexPriceMap;
            case MSXJCCoinSelectedPrice.NEW:
              return state.allCoinTickersMap;
          }
        }));
        if (priceType == MSXJCCoinSelectedPrice.NEW) {
          ref.watch(provider.select((state) => state.latestTrades));
        }
      }
      ref.watch(futuresStateProvider(type: _coinType).select((v) => v.allPositionList));
      pList =
          ref.read(futuresStateProvider(type: _coinType).select((value) => value.allPositionList));
      _updateTotalPnlValue();
      return Text(_totalPnl,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontSize: 14,
              color: _totalPnlColor ?? context.cvColors().textFirst,
              fontWeight: MSXFontWeightXT.medium));
    });
  }

  void _updateTotalPnlValue() {
    var value = Decimal.zero;
    Color valueColor;
    if (pList.isEmpty) {
      _totalPnl = formatTotalPnlValue(Decimal.zero);
      _totalPnlColor = context.cvColors().textFirst;
      return;
    }
    for (final model in pList) {
      /// 未实现盈亏只需要考虑自己的仓位
      /// 计算公式
      if (model.positionSize.decimal > 0.decimal) {
        MSXFuturesPositionMath positionMath =
            MSXFuturesPositionMath(coinType: _coinType, position: model);
        final floatRealised =
            Decimal.tryParse(positionMath.mathFloatProfit(isMathOwn: true));
        if (floatRealised == null) {
          _totalPnl = '--';
          _totalPnlColor = context.cvColors().textFirst;
          return;
        }
        value += floatRealised;
      }
    }
    if (value == Decimal.zero) {
      valueColor = context.cvColors().textFirst;
    } else if (value > Decimal.zero) {
      valueColor = context.cvColors().positive;
    } else {
      valueColor = context.cvColors().negative;
    }

    _totalPnl = formatTotalPnlValue(value);
    _totalPnlColor = valueColor;
  }
}
