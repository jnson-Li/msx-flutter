import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_rwa/msx_rwa_futures_close_policy.dart';
import 'package:msx/msx_widgets/msx_loading.dart';

final _pendingSessionChecks = <BuildContext>{};
int _loadingSessionChecks = 0;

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
    final closed = await MSXRwaFuturesClosePolicy.instance
        .requiresLimitPrice(market, symbols);
    return context.mounted ? closed : null;
  } catch (error) {
    logger.e('RWA持仓操作时段校验失败 type=${error.runtimeType}');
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
