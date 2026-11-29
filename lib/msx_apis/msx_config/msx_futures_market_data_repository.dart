import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_futures_symbol_parser.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

typedef MSXFuturesConfigLoader = Future<List<MSXFuturesSymbolModel>> Function(
    MSXKlineMarketType market);

/// RWA 公共币对配置复用 U 本位路径，通过 assetType 隔离；模拟盘保留原路径。
String futuresMarketSymbolListPath(MSXKlineMarketType market) =>
    market == MSXKlineMarketType.rwaFutures
        ? '/ex/future-u/market/public/symbol/list'
        : '${market.futuresApiPath('market')}/public/symbol/list';

Map<String, dynamic> futuresMarketSymbolListParams(MSXKlineMarketType market) =>
    {
      if (market == MSXKlineMarketType.rwaFutures)
        'assetType': msxRwaFuturesAssetType
      else ...{
        'isPredict': true,
        'isDelivery': true,
        // U 本位币合约传 0，模拟盘、币本位不带该参数。
        if (msxFuturesAssetTypeForMarketKey(market.futuresMarketKey()) != null)
          'assetType': msxCryptoFuturesAssetType,
      },
    };

/// 列表省略品种会返回混合档位，RWA 列表通过 assetType 限定范围。
Map<String, dynamic> futuresLeverageBracketListParams(
  MSXKlineMarketType market,
) =>
    {
      if (market == MSXKlineMarketType.rwaFutures) 'assetType': msxRwaFuturesAssetType,
    };

/// 公共配置以市场为边界；RWA 不读取普通 U 本位内存或本地配置。
class MSXFuturesMarketDataRepository {
  MSXFuturesMarketDataRepository({MSXFuturesConfigLoader? loader,
      DateTime Function()? clock})
      : _clock = clock ?? DateTime.now,
        _loader = loader ?? _fetch,
        _customLoader = loader != null;

  static final instance = MSXFuturesMarketDataRepository();
  final DateTime Function() _clock;
  final MSXFuturesConfigLoader _loader;
  final bool _customLoader;
  final _snapshots = <MSXKlineMarketType, List<MSXFuturesSymbolModel>>{};
  final _updated = <MSXKlineMarketType, DateTime>{};
  final _pending = <MSXKlineMarketType, Future<List<MSXFuturesSymbolModel>>>{};

  static Future<List<MSXFuturesSymbolModel>> _fetch(
      MSXKlineMarketType market) async {
    // RWA 交易、行情和独立详情共用配置加载入口，保留数组/带 symbols 包装的
    // 响应及开关兼容解析；请求参数沿用交易页的 assetType，避免混入普通合约。
    if (market == MSXKlineMarketType.rwaFutures) {
      // RWA 合约目录约 626KB，gzip 后约 88KB；普通合约分支保持原请求。
      final result = await MSXRequest().getGzipJson(
        path: futuresMarketSymbolListPath(market),
        queryParameters: futuresMarketSymbolListParams(market),
      );
      return msxRwaFuturesSymbolsFromResponse(result);
    }
    if (market.isDemoFutures()) {
      final result = await MSXRequest().get(
        path: futuresMarketSymbolListPath(market),
        topDomain: market.isDemoFutures()
            ? MSXAppInfoManager().getFuturesDemoTopDomain()
            : 'app',
        queryParameters: futuresMarketSymbolListParams(market),
      );
      return (result as List)
          .map((e) => MSXFuturesSymbolModel.fromMap(e))
          .toList();
    }
    return MSXFuturesMarketConfigRepository()
        .refreshFromApi(isUFutures: !market.isCoinMode);
  }

  /// 已完成的目录快照，可在 Widget 构建和事件回调中同步读取。
  List<MSXFuturesSymbolModel> cachedSymbols(MSXKlineMarketType market) =>
      _snapshots[market] ?? const [];

  List<MSXFuturesSymbolModel> peek(MSXKlineMarketType market) {
    if (_snapshots.containsKey(market) || _customLoader ||
        market == MSXKlineMarketType.rwaFutures ||
        market.isDemoFutures()) {
      return _snapshots[market] ?? const [];
    }
    return MSXFuturesMarketConfigRepository()
        .getAllMarketConfig(isUFutures: !market.isCoinMode);
  }

  static MSXKlineMarketType marketForApi(String api) {
    return [
      MSXKlineMarketType.rwaFutures,
      MSXKlineMarketType.simUType,
      MSXKlineMarketType.simCType,
      MSXKlineMarketType.cType,
      MSXKlineMarketType.uType
    ].firstWhere((market) => market.futuresMarketKey() == api,
        orElse: () => throw ArgumentError('Unsupported futures market'));
  }

  MSXFuturesSymbolModel? symbol(MSXKlineMarketType market, String? symbol) {
    for (final config in peek(market)) {
      if (config.symbol == symbol) return config;
    }
    return null;
  }

  /// 详情页可直接解析配置，无需等待交易页初始化。
  Future<MSXFuturesSymbolModel?> resolve(
      MSXKlineMarketType market, String? symbol) async {
    final configs = await load(market);
    for (final config in configs) {
      if (config.symbol == symbol) return config;
    }
    return null;
  }

  /// 合并同市场并发请求；失败保留旧快照并向调用方报错，便于页面重试。
  Future<List<MSXFuturesSymbolModel>> load(MSXKlineMarketType market,
      {bool refresh = false}) {
    // 其他入口正在主动刷新时，有效快照仍可服务首屏，不能反过来阻塞缓存读取。
    // 无有效快照或显式刷新才加入在途任务，继续保留同市场并发合并。
    final updated = _updated[market];
    if (!refresh &&
        updated != null &&
        _clock().difference(updated).inSeconds < 30) {
      return Future.value(_snapshots[market]);
    }
    final pending = _pending[market];
    if (pending != null) return pending;
    final request = _load(market);
    _pending[market] = request;
    return request;
  }

  Future<List<MSXFuturesSymbolModel>> _load(MSXKlineMarketType market) async {
    try {
      final result =
          List<MSXFuturesSymbolModel>.unmodifiable(await _loader(market));
      _snapshots[market] = result;
      _updated[market] = _clock();
      return result;
    } finally {
      _pending.remove(market);
    }
  }
}
