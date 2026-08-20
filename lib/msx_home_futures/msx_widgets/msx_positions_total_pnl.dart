import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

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
    return Container(
      height: 32,
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: context.cvColors().borderSubtle,
          width: 0.5, // 边框宽度
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Text(context.l10n().futures_total_profit_loss,
                  style: TextStyle(
                      fontSize: 12,
                      color: context.cvColors().textFirst,
                      fontWeight: MSXFontWeightXT.medium))),
          Padding(padding: const EdgeInsets.only(right: 12), child: _totalPnlValueText()),
        ],
      ),
    );
  }

  Widget _totalPnlValueText() {
    return Consumer(builder: (context, ref, child) {
      ref.watch(futuresStateProvider(type: _coinType).select((v) => v.allMarkPriceMap));
      ref.watch(futuresStateProvider(type: _coinType).select((v) => v.allPositionList));
      pList =
          ref.read(futuresStateProvider(type: _coinType).select((value) => value.allPositionList));
      _updateTotalPnlValue();
      return Text(_totalPnl,
          style: TextStyle(
              fontSize: 12,
              color: _totalPnlColor ?? context.cvColors().textFirst,
              fontWeight: MSXFontWeightXT.medium));
    });
  }

  void _updateTotalPnlValue() {
    double value = 0;
    Color valueColor;
    if (pList.isEmpty) {
      _totalPnl = "0 USDT";
      _totalPnlColor = context.cvColors().textFirst;
      return;
    }
    for (final model in pList) {
      /// 未实现盈亏只需要考虑自己的仓位
      /// 计算公式
      if (model.positionSize.decimal > 0.decimal) {
        MSXFuturesPositionMath positionMath =
            MSXFuturesPositionMath(coinType: _coinType, position: model);
        final floatRealised = positionMath.mathFloatProfit(isMathOwn: true).toDoubleOrNull() ?? 0.0;
        value += floatRealised;
      }
    }
    String formattedNum = value.toString().toDecimalString(minDigits: 2, scale: 2)!;
    String operator = "";
    if (value == 0.0) {
      valueColor = context.cvColors().textFirst;
      formattedNum = "0";
    } else if (value > 0) {
      valueColor = context.cvColors().positive;
      // operator = "+";
    } else {
      valueColor = context.cvColors().negative;
    }

    _totalPnl = "$operator$formattedNum USDT";
    _totalPnlColor = valueColor;
  }
}
