import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';

/// 小 K 线优先使用交易页提供的当前产品配置，避免 RWA 回查普通现货缓存。
/// 切换币对期间只接受与当前 symbol 匹配的配置，防止沿用上一币对精度。
MSXSpotMarketConfig? resolveMiniKlineSpotConfig({
  required String symbol,
  MSXSpotMarketConfig? pageConfig,
  required MSXSpotMarketConfig? Function() loadCachedConfig,
}) {
  if (pageConfig != null &&
      pageConfig.symbol?.toLowerCase() == symbol.toLowerCase()) {
    return pageConfig;
  }
  return loadCachedConfig();
}
