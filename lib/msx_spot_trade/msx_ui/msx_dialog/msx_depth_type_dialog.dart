import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';

Future<MSXDepthType?> showDepthTypeDialog(BuildContext context,
    {String? baseCurrency,
    String? quoteCurrency,
    required MSXDepthType initDepthType}) async {
  var list = [
    '${context.l10n().count}($baseCurrency)',
    '${context.l10n().accumulate}($baseCurrency)',
    '${context.l10n().count}($quoteCurrency)',
    '${context.l10n().accumulate}($quoteCurrency)',
  ];
  var initIndex = 0;
  switch (initDepthType) {
    case MSXDepthType.countBase:
      initIndex = 0;
      break;
    case MSXDepthType.accumulateBase:
      initIndex = 1;
      break;
    case MSXDepthType.countQuote:
      initIndex = 2;
      break;
    case MSXDepthType.accumulateQuote:
      initIndex = 3;
      break;
  }
  var dialog =
      await showItemChooseDialog(context, list: list, selectedIndex: initIndex);
  if (dialog == null) {
    return null;
  }
  switch (dialog['index']) {
    case 0:
      return MSXDepthType.countBase;
    case 1:
      return MSXDepthType.accumulateBase;
    case 2:
      return MSXDepthType.countQuote;
    case 3:
      return MSXDepthType.accumulateQuote;
    default:
      return MSXDepthType.countBase;
  }
}

enum MSXDepthType {
  countBase, //数量（btc）
  accumulateBase, //累计（btc）
  countQuote, //数量（usdt）
  accumulateQuote //累计（usdt）
}

/// 当前数量类型对应的计量币种：按计价币统计时取 quote，按基础币统计时取 base。
///
/// 盘口标题需要在买卖文案后面展示该币种，例如 `Sell(BTC)`。
String depthAmountCurrency({
  required MSXDepthType depthType,
  required String baseCurrency,
  required String quoteCurrency,
}) {
  switch (depthType) {
    case MSXDepthType.countQuote:
    case MSXDepthType.accumulateQuote:
      return quoteCurrency;
    case MSXDepthType.countBase:
    case MSXDepthType.accumulateBase:
      return baseCurrency;
  }
}

String depthTypeToString(BuildContext context, bool isSpotTradePage,
    {required MSXDepthType depthType,
    String? baseCurrency,
    String? quoteCurrency}) {
  var str = isSpotTradePage ? '\n' : '';
  switch (depthType) {
    case MSXDepthType.countBase:
      return '${context.l10n().count}$str($baseCurrency)';
    case MSXDepthType.accumulateBase:
      return '${context.l10n().accumulate}$str($baseCurrency)';
    case MSXDepthType.countQuote:
      return '${context.l10n().count}$str($quoteCurrency)';
    case MSXDepthType.accumulateQuote:
      return '${context.l10n().accumulate}$str($quoteCurrency)';
  }
}
