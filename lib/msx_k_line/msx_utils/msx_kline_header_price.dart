import 'package:msx/msx_k_line/msx_utils/msx_kline_price_basis.dart';
import 'package:msx/msx_k_line/msx_widget/msx_market_current_widget.dart';

/// 用这笔 ticker 的今开覆盖行情头。
/// 空值表示没有时区今开，必须清掉上一笔，标记价涨跌幅才会退回 rawOpen。
/// copyWith 的 ?? 会把空值留成旧开盘价，所以这里直接赋值。
MSXMarketCurrentHeaderWidgetModel msxKlineApplyTickerOpen(
  MSXMarketCurrentHeaderWidgetModel model,
  String? open,
) {
  model.open = open;
  return model;
}

/// 标记价推送只更新标记价、跳动方向和折合价。最新价、今开和涨跌幅保持不动。
/// 折合价算不出来时保留上一笔，避免折算暂时失败把约等于打成未知。
MSXMarketCurrentHeaderWidgetModel msxKlineHeaderAfterMarkPrice({
  required MSXMarketCurrentHeaderWidgetModel? previous,
  required String? price,
  required String? equivalent,
}) {
  final compare = msxKlinePriceTickCompare(previous?.markPrice, price);
  final model = (previous ?? MSXMarketCurrentHeaderWidgetModel()).copyWith(
    isEnableMarkPrice: true,
    markPrice: price,
    markPriceCompare: compare ?? previous?.markPriceCompare,
  );
  if (equivalent != null) {
    model.markEqPrice = equivalent;
  }
  return model;
}
