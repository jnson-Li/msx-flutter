import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';

bool isUsableSpotSymbol(MSXSpotMarketConfig? config) {
  return config != null &&
      config.symbol?.trim().isNotEmpty == true &&
      config.baseCurrency?.trim().isNotEmpty == true &&
      config.quoteCurrency?.trim().isNotEmpty == true &&
      config.state != MSXSpotMarketState.delisted &&
      config.displayLevel != MSXSpotMarketDisplayLevel.none;
}

/// 优先恢复指定/上次币对，再选固定默认币对（RWA 不设置）；最后按配置顺序选可用市场。
/// 不构造虚拟配置，缺少真实配置时由页面展示加载或重试状态。
MSXSpotMarketConfig? selectSpotSymbol(
  List<MSXSpotMarketConfig> configs, {
  required String preferredSymbol,
  required String defaultSymbol,
  bool Function(MSXSpotMarketConfig)? allowAlternative,
}) {
  for (final symbol in [preferredSymbol, defaultSymbol]) {
    for (final config in configs) {
      if (config.symbol?.toLowerCase() == symbol.trim().toLowerCase() &&
          isUsableSpotSymbol(config)) {
        return config;
      }
    }
  }
  for (final config in configs) {
    if (isUsableSpotSymbol(config) &&
        config.state == MSXSpotMarketState.online &&
        config.displayLevel == MSXSpotMarketDisplayLevel.full &&
        allowAlternative?.call(config) == true) {
      return config;
    }
  }
  return null;
}
