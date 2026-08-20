import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_alert_bottom_sheet.dart';

/// 交易对数据模型,测试
class MSXEventSymbolData {
  final String name;
  final String symbol;
  final String higherPayoutRatio;
  final String lowerPayoutRatio;

  MSXEventSymbolData({
    required this.name,
    required this.higherPayoutRatio,
    required this.lowerPayoutRatio,
    required this.symbol,
  });
}

/// 显示切换币对弹窗
Future showEventSwitchSymbolDialog(
  BuildContext context, {
  required List<MSXEventSymbolData> symbols,
  required ValueChanged<MSXEventSymbolData> onSelected,
}) {
  return showCustomBottomSheet(
    context,
    title: '',
    isShowCancel: false,
    isShowConfirm: false,
    customWidgets: [
      MSXEventSwitchSymbolDialog(
        symbols: symbols,
        onSelected: onSelected,
      ),
    ],
  );
}

/// 切换币对弹窗
class MSXEventSwitchSymbolDialog extends StatelessWidget {
  const MSXEventSwitchSymbolDialog({
    super.key,
    required this.symbols,
    required this.onSelected,
  });

  final List<MSXEventSymbolData> symbols;
  final ValueChanged<MSXEventSymbolData> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 16),
        _buildTableHeader(context),
        ...symbols.map((symbol) => _buildSymbolRow(context, symbol)),
        const SizedBox(height: 16),
      ],
    );
  }

  /// 表头
  Widget _buildTableHeader(BuildContext context) {
    return Container(
      height: 40,
      alignment: Alignment.center,
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child: Text(
              context.l10n().event_trading_symbol,
              style: context.cvColors().textThird.s12W400,
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            flex: 1,
            child: Text(
              context.l10n().event_increased_payment_rate,
              style: context.cvColors().textThird.s12W400,
              textAlign: TextAlign.right,
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            flex: 1,
            child: Text(
              context.l10n().event_deduction_payment_rate,
              style: context.cvColors().textThird.s12W400,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  /// 交易对行
  Widget _buildSymbolRow(BuildContext context, MSXEventSymbolData symbol) {
    return InkWell(
      onTap: () {
        if(Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        onSelected(symbol);
      },
      child: Container(
        height: 40,
        alignment: Alignment.center,
        child: Row(
          children: [
            Expanded(
              flex: 1,
              child: Text(
                symbol.name,
                style: context.cvColors().textFirst.s14W500,
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              flex: 1,
              child: Text(
                symbol.higherPayoutRatio,
                style: context.cvColors().textFirst.s14W500,
                textAlign: TextAlign.right,
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              flex: 1,
              child: Text(
                symbol.lowerPayoutRatio,
                style: context.cvColors().textFirst.s14W500,
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
