import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_widgets/msx_order_symbol_select_dialog.dart';

Future<void> spotSymbolSelect(
  BuildContext context, {
  List<MSXSpotMarketConfig?>? symbolList,
  MSXSpotMarketConfig? hasSelectSymbol,
  required ValueChanged<MSXSpotMarketConfig?> callBack,
}) {
  return showMSXOrderSymbolSelectSheet(
    context,
    child: MSXSpotSymbolSelectDialog(
      callBack: callBack,
      symbolList: symbolList,
      hasSelectSymbol: hasSelectSymbol,
    ),
  );
}

class MSXSpotSymbolSelectDialog extends StatelessWidget {
  const MSXSpotSymbolSelectDialog({
    super.key,
    required this.callBack,
    this.symbolList,
    this.hasSelectSymbol,
  });

  final ValueChanged<MSXSpotMarketConfig?> callBack;
  final List<MSXSpotMarketConfig?>? symbolList;
  final MSXSpotMarketConfig? hasSelectSymbol;

  @override
  Widget build(BuildContext context) {
    return MSXOrderSymbolSelectDialog<MSXSpotMarketConfig>(
      symbols: symbolList ?? const [],
      selectedSymbol: hasSelectSymbol?.symbol,
      allLabel: context.l10n().spot_all_symbol,
      symbolOf: (item) => item.symbol,
      labelOf: (item) => item.displayName,
      onSelected: callBack,
    );
  }
}
