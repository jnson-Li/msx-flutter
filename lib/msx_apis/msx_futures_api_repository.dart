import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';

import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';

/// 合约核心仓库
class MSXFuturesCoreRepository {

  ///获取U本位币种配置列表
  Future<List<MSXFuturesSymbolModel>?> getFuturesUMarketConfigList({bool noCache = false}) async {
    if (noCache == false) {
      final list = MSXFuturesMarketConfigRepository().getAllMarketConfig(isUFutures: true);
      return list;
    }
    final list = await MSXFuturesMarketConfigRepository().getFuturesMarketConfigFromApi(isUFutures: true);
    return list;
  }

  ///获取币本位币种配置列表
  Future<List<MSXFuturesSymbolModel>?> getFuturesBMarketConfigList({bool noCache = false}) async {
    if (noCache == false) {
      final list = MSXFuturesMarketConfigRepository().getAllMarketConfig(isUFutures: false);
      return list;
    }
    final list = await MSXFuturesMarketConfigRepository().getFuturesMarketConfigFromApi(isUFutures: false);
    return list;
  }
}