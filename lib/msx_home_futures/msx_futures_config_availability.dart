import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';

/// 只有完整币种信息及有效面值才能驱动合约行情和下单；缺省 BTC/USDT 仅用于展示。
bool isUsableFuturesConfig(MSXFuturesSymbolModel? config) =>
    config != null &&
    config.symbol.trim().isNotEmpty &&
    config.baseCoin.trim().isNotEmpty &&
    config.quoteCoin.trim().isNotEmpty &&
    config.contractSize.isFinite &&
    config.contractSize > 0 &&
    config.minQty.isFinite &&
    config.minQty > 0;

/// RWA 初始化时没有可显示的合约配置，不使用传统合约的 BTC 占位文案。
String futuresSymbolFallbackText({required bool isRwa}) =>
    isRwa ? '--' : 'BTC/USDT';

/// RWA 合约顶部可以根据 session 状态显示休市标签；其他合约保持 24h 涨跌幅展示。
bool shouldShowRwaFuturesClosedTag(MSXKlineMarketType market) =>
    market == MSXKlineMarketType.rwaFutures;

/// 与 K 线详情保持一致：首次空响应不展示时段，后台空响应保留上次快照。
/// previous 必须属于当前币对，切换币对时由调用方先清理，避免沿用其它标的状态。
MSXRwaSpotSession? rwaFuturesHeaderSessionAfterRefresh({
  required MSXRwaSpotSession? previous,
  required MSXRwaSpotSession? incoming,
}) =>
    incoming ?? previous;

/// 交易页只在 RWA session 表示 CLOSED 或 HALTED 时显示“休市中”。
bool isRwaFuturesSessionClosed(MSXRwaSpotSession? session, DateTime now) {
  if (session == null) return false;
  final status = resolveRwaSpotSession(session, now);
  return status == MSXMarketSession.closed ||
      status == MSXMarketSession.nonTrading;
}

/// RWA 合约没有交割倒计时；传统交割合约继续保留该信息。
bool shouldShowFuturesDeliveryCountdown(MSXKlineMarketType market) =>
    market != MSXKlineMarketType.rwaFutures;

/// RWA 合约不展示普通合约的“我的卡券”页面，其它市场保持原有页面列表。
List<MSXJCFuturesPageType> visibleFuturesPages({
  required MSXKlineMarketType market,
  required List<MSXJCFuturesPageType> pageTypes,
}) {
  final visiblePages = List<MSXJCFuturesPageType>.from(pageTypes);
  if (market == MSXKlineMarketType.rwaFutures) {
    visiblePages.remove(MSXJCFuturesPageType.coupons);
  }
  return visiblePages;
}
