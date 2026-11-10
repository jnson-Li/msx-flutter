import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// 仅即时市价单复核 RWA 休市状态；计划、跟踪和限价委托保留原有规则。
bool needsRwaMarketOrderSessionCheck(
  MSXKlineMarketType market,
  MSXFuturesOrderType orderType,
) =>
    market == MSXKlineMarketType.rwaFutures &&
    orderType == MSXFuturesOrderType.MARKET;

/// 提交前等待最新 session；查询失败、页面失效或订单目标变化时均停止提交。
Future<bool> canSubmitFuturesMarketOrder({
  required MSXKlineMarketType market,
  required MSXFuturesOrderType orderType,
  required Future<bool?> Function() loadLimitOnly,
  required bool Function() isCurrent,
  required void Function() onClosed,
}) async {
  if (!needsRwaMarketOrderSessionCheck(market, orderType)) return isCurrent();
  final limitOnly = await loadLimitOnly();
  if (!isCurrent() || limitOnly == null) return false;
  if (limitOnly) {
    onClosed();
    return false;
  }
  return true;
}

/// Capture the values that identify the order before waiting for the session.
class MSXFuturesMarketOrderDraft {
  const MSXFuturesMarketOrderDraft({
    required this.symbolId,
    required this.side,
    required this.quantity,
    required this.slider,
  });

  final int symbolId;
  final MSXPositionDirection side;
  final String quantity;
  final int slider;

  bool matches(MSXFuturesMarketOrderDraft current) =>
      symbolId == current.symbolId &&
      side == current.side &&
      quantity == current.quantity &&
      slider == current.slider;
}
