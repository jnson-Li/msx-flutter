import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_price_basis.dart';

/// K 线标记价查询参数。只加在 `/q/kline` 上，最新价请求不带这个字段。
const String msxKlineMarkPriceType = 'mark';

/// 币币 U 本位和 RWA 合约的 K 线跟随最新价/标记价。竖屏和全屏都读这份选择，其他市场保持最新价。
bool msxKlineSeriesFollowsPriceBasis(MSXKlineMarketType marketType) {
  return marketType == MSXKlineMarketType.uType ||
      marketType == MSXKlineMarketType.rwaFutures;
}

/// 普通合约竖屏头部是否展示最新价/标记价。
/// 与 K 线跟随范围相同。币本位等市场继续显示最新价，并在下方单独展示标记价格。
bool msxKlineHeaderEnablesPriceBasis(MSXKlineMarketType marketType) {
  return msxKlineSeriesFollowsPriceBasis(marketType);
}

/// 全屏没有切换入口，沿用竖屏保存的价格基准。
/// 币币 U 本位和 RWA 合约选了标记价时，全屏 K 线也请求标记价；其他市场忽略这份记录。
MSXKlinePriceBasis msxKlineFullscreenSeries({
  required MSXKlineMarketType marketType,
  required MSXKlinePriceBasis stored,
}) {
  if (!msxKlineSeriesFollowsPriceBasis(marketType)) {
    return MSXKlinePriceBasis.latest;
  }
  return stored;
}

/// 当前是否请求标记价 K 线。
bool msxKlineUsesMarkSeries({
  required MSXKlineMarketType marketType,
  required MSXKlinePriceBasis basis,
}) {
  return basis == MSXKlinePriceBasis.mark &&
      msxKlineSeriesFollowsPriceBasis(marketType);
}

/// WebSocket 标记价交易对。`btc_usdt` 变为 `btc_mark`，报价币整段换成 mark。
String? msxKlineMarkStreamSymbol(String symbol) {
  final trimmed = symbol.trim();
  final separator = trimmed.lastIndexOf('_');
  if (separator <= 0 || separator >= trimmed.length - 1) {
    return null;
  }
  return '${trimmed.substring(0, separator)}_mark'.toLowerCase();
}

/// 标记价订阅用标记价交易对，最新价用原交易对。RWA 不带时区。
List<Object> msxFuturesKlineTopicArgs({
  required bool rwa,
  required String symbol,
  required String interval,
  required int timezone,
  required bool markSeries,
}) {
  final stream =
      markSeries ? (msxKlineMarkStreamSymbol(symbol) ?? symbol) : symbol;
  if (rwa) {
    return [stream, interval];
  }
  return [stream, interval, timezone];
}

/// 推送里的交易对必须等于当前订阅。标记价推送是 `btc_mark`，不能写进最新价 K 线。
bool msxKlineAcceptsStreamSymbol({
  required String tradingSymbol,
  required String streamSymbol,
  required bool markSeries,
}) {
  final expected = markSeries
      ? (msxKlineMarkStreamSymbol(tradingSymbol) ?? tradingSymbol)
      : tradingSymbol;
  return streamSymbol.toLowerCase() == expected.toLowerCase();
}

/// 合约 K 线查询参数。标记价才附加 `priceType=mark`，避免最新价请求被改掉。
Map<String, dynamic> msxFuturesKlineQueryParameters({
  required String symbol,
  required String interval,
  required int timezone,
  int? startTime,
  int? endTime,
  int? limit,
  String? priceType,
}) {
  final query = <String, dynamic>{
    'symbol': symbol,
    'interval': interval,
    'startTime': startTime,
    'endTime': endTime,
    'limit': limit,
    'timezone': timezone,
  };
  if (priceType != null && priceType.isNotEmpty) {
    query['priceType'] = priceType;
  }
  return query;
}
