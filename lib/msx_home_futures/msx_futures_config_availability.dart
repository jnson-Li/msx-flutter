import 'package:decimal/decimal.dart';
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
    (Decimal.tryParse(config.tradeContractSize) ?? Decimal.zero) > Decimal.zero &&
    (Decimal.tryParse(config.tradeMinQty) ?? Decimal.zero) > Decimal.zero;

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

/// 交易页在休市、停牌或非交易时段拦截市价。顶部标签各自显示，不都改成休市。
bool isRwaFuturesSessionClosed(MSXRwaSpotSession? session, DateTime now) {
  if (session == null) return false;
  final status = resolveRwaSpotSession(session, now);
  return status == MSXMarketSession.closed ||
      status == MSXMarketSession.halted ||
      status == MSXMarketSession.nonTrading;
}

/// 即时市价单同时遵守接口下单权限和时段限制，不改变顶部盘前/盘中/盘后标签。
/// canPlaceOrder=false 的响应不能被本地时间到点推算为可交易，必须等待最新接口允许。
bool isRwaFuturesMarketOrderBlocked(MSXRwaSpotSession? session, DateTime now) =>
    session != null &&
    (!session.canPlaceOrder || isRwaFuturesSessionClosed(session, now));

/// 倒计时和到点刷新必须共用服务器校正时间。
/// 手机墙钟慢于服务器时，若等到墙钟走到 endAt 才刷新，倒计时已经是 00:00:00，页面仍停在旧时段。
bool rwaSessionRefreshDue({
  required DateTime serverNow,
  required DateTime? nextFetchAt,
}) {
  final due = nextFetchAt?.toUtc();
  if (due == null) return false;
  return !serverNow.toUtc().isBefore(due);
}

/// 请求还没返回时，保留更早的未来边界。已经到点才先延后重试，避免每秒重入。
DateTime rwaSessionDeadlineWhileLoading({
  required DateTime serverNow,
  required DateTime? nextFetchAt,
  Duration retry = rwaSpotSessionRetryDelay,
}) {
  final due = nextFetchAt?.toUtc();
  final now = serverNow.toUtc();
  if (due != null && now.isBefore(due)) return due;
  return now.add(retry);
}

/// 交易页每秒重算的结果：顶部时段、休市限制，以及是否该拉下一段。
class MSXRwaFuturesSessionTick {
  const MSXRwaFuturesSessionTick({
    required this.session,
    required this.closed,
    required this.fetchDue,
  });

  final MSXMarketSession? session;
  /// 市价不可交易，包括休市与接口显式拒绝，不代表顶部标签必须是休市。
  final bool closed;
  final bool fetchDue;
}

/// 用服务器时钟沿已有时间表向后切。后面还有时段时立刻进入下一段；
/// 已经是最后一段时保持原时段，并在结束点标记需要重新请求下一交易日。
MSXRwaFuturesSessionTick rwaFuturesSessionTick({
  required MSXRwaSpotSession data,
  required DateTime now,
  required DateTime? nextFetchAt,
}) {
  return MSXRwaFuturesSessionTick(
    session: resolveRwaSpotSession(data, now),
    closed: isRwaFuturesMarketOrderBlocked(data, now),
    fetchDue: rwaSessionRefreshDue(serverNow: now, nextFetchAt: nextFetchAt),
  );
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
  visiblePages.removeWhere((page) => page == MSXJCFuturesPageType.none);
  if (market == MSXKlineMarketType.rwaFutures) {
    visiblePages.remove(MSXJCFuturesPageType.coupons);
  }
  return visiblePages;
}
