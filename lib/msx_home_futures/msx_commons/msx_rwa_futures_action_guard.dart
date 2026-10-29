import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_rwa/msx_rwa_futures_close_policy.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_market_order_preflight.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_rwa_futures_session_state.dart';

final _pendingSessionChecks = <BuildContext>{};
int _loadingSessionChecks = 0;

/// 默认复用合约时段服务；允许页面作用域注入离线实现以验证操作边界。
final rwaFuturesActionSessionPolicyProvider =
    Provider<MSXRwaFuturesClosePolicy>((ref) => MSXRwaFuturesClosePolicy.instance);

/// 追单等即时市价操作：顶部已确认该币对休市时立即拦截；否则请求最新时段。
/// 使用目标委托的币对，不借用当前选中的其他币对；确认后仍走同一复核入口。
Future<bool> canSubmitFuturesMarketAction(
  BuildContext context, {
  required MSXKlineMarketType market,
  required MSXFuturesSymbolModel symbol,
  required bool Function() isCurrent,
}) async {
  if (!isCurrent()) return false;
  final scope = ProviderScope.containerOf(context, listen: false);
  if (market == MSXKlineMarketType.rwaFutures &&
      scope.read(rwaFuturesSessionClosedProvider(symbol.id))) {
    showRwaFuturesMarketClosedTip(context);
    return false;
  }
  return canSubmitFuturesMarketOrder(
    market: market,
    orderType: MSXFuturesOrderType.MARKET,
    loadLimitOnly: () => loadRwaFuturesLimitOnly(context,
        market: market, symbols: [symbol]),
    isCurrent: isCurrent,
    onClosed: () => showRwaFuturesMarketClosedTip(context),
  );
}

/// null 表示请求失败或入口已销毁，调用方必须停止操作；false 才表示允许既有市价流程。
Future<bool?> loadRwaFuturesLimitOnly(
  BuildContext context, {
  required MSXKlineMarketType market,
  required Iterable<MSXFuturesSymbolModel> symbols,
}) async {
  // 同一入口查询期间忽略重复点击，避免新增异步校验后并发打开弹窗或重复下单。
  if (!_pendingSessionChecks.add(context)) return null;
  final showLoading = market == MSXKlineMarketType.rwaFutures;
  if (showLoading && _loadingSessionChecks++ == 0) MSXLoading.show();
  void releasePendingCheck() {
    _pendingSessionChecks.remove(context);
  }

  try {
    final closed = await ProviderScope.containerOf(context, listen: false)
        .read(rwaFuturesActionSessionPolicyProvider)
        .requiresLimitPrice(market, symbols);
    return context.mounted ? closed : null;
  } catch (error) {
    logger.e('RWA合约操作时段校验失败 type=${error.runtimeType}');
    if (context.mounted) XCMToast.error(context.l10n().webview_load_fail);
    return null;
  } finally {
    releasePendingCheck();
    if (showLoading && --_loadingSessionChecks == 0) MSXLoading.dismiss();
  }
}

void showRwaFuturesMarketClosedTip(BuildContext context) {
  XCMToast.error(context.l10n().rwa_spot_closed_market_order_tip);
}
