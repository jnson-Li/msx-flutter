import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// RWA 跟单契约未确认，禁止用普通 U 本位接口和全局带单状态替代。
/// 其它市场保留既有跟单策略，由原来的币本位/模拟盘条件继续控制。
bool shouldLoadOrdinaryCopyTrade(MSXKlineMarketType market) =>
    market != MSXKlineMarketType.rwaFutures;

/// RWA 合约交易对未返回有效默认杠杆时，页面和调整弹窗统一按 1X 展示。
int resolveRwaDefaultLeverage(int configuredLeverage) =>
    configuredLeverage > 0 ? configuredLeverage : 1;

/// RWA 未配置仓位模式时默认全仓；其它市场保留逐仓缺省行为。
String resolveDefaultFuturesPositionType({
  required MSXKlineMarketType market,
  String? configuredPositionType,
}) {
  if (configuredPositionType == 'CROSSED' ||
      configuredPositionType == 'ISOLATED') {
    return configuredPositionType!;
  }
  return market == MSXKlineMarketType.rwaFutures ? 'CROSSED' : 'ISOLATED';
}
