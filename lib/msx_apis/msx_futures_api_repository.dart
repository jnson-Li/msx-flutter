import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';

import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';

/// 合约核心仓库
class MSXFuturesCoreRepository {
  /// 所有入口传入真实市场，RWA 配置由独立缓存加载。
  Future<List<MSXFuturesSymbolModel>> getMarketConfigList(
      MSXKlineMarketType market, {bool noCache = false}) {
    return MSXFuturesMarketDataRepository.instance.load(market, refresh: noCache);
  }


  ///获取U本位币种配置列表
  Future<List<MSXFuturesSymbolModel>?> getFuturesUMarketConfigList({bool noCache = false}) async {
    return getMarketConfigList(MSXKlineMarketType.uType, noCache: noCache);
  }

  /// 币本位也经过共享入口，避免行情、首页和交易弹层各自拉目录。
  Future<List<MSXFuturesSymbolModel>?> getFuturesBMarketConfigList({bool noCache = false}) async {
    return getMarketConfigList(MSXKlineMarketType.cType, noCache: noCache);
  }
}
