import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_widgets/msx_order_symbol_select_dialog.dart';

Future<void> showMSXSymbolCurrencyChooseSheet(
  BuildContext context, {
  required List<Pair<String, String?>> options,
  required String? selectedId,
  required bool searchCurrency,
  required ValueChanged<Pair<String, String?>> onSelected,
}) {
  final strings = context.l10n();
  return showMSXOrderSymbolSelectSheet(
    context,
    child: MSXOrderSymbolSelectDialog<Pair<String, String?>>(
      symbols: List.of(options),
      selectedSymbol: selectedId,
      allLabel: searchCurrency ? strings.all_coin : strings.spot_all_symbol,
      searchHint:
          searchCurrency ? strings.search_coin : strings.spot_search_symbol,
      symbolOf: (item) => item.second,
      labelOf: (item) => item.first.toUpperCase(),
      onSelected: (item) {
        if (item != null) onSelected(item);
      },
    ),
  );
}
