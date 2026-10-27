import 'msx_spot_product.dart';

/// 现货与 RWA 共用业务模型，但 HTTP 请求必须由产品入口选择独立路径。
class MSXSpotApiPaths {
  const MSXSpotApiPaths(this.product);

  final MSXSpotProduct product;

  String get orderBase =>
      product == MSXSpotProduct.rwa ? '/ex/spot/order/rwa' : '/ex/spot/order';

  String get marketPublicBase => product == MSXSpotProduct.rwa
      ? '/ex/spot/market/rwa/public'
      : '/ex/spot/market/public';

  String order(String resource) => '$orderBase/$resource';

  String market(String resource) => '$marketPublicBase/$resource';

  /// 交易对配置共用路径，查询参数由 assetType 明确区分两栏。
  String get symbol => '/ex/spot/market/public/symbol';
  int get symbolAssetType => product == MSXSpotProduct.rwa ? 1 : 0;

  /// 24 小时行情与交易对配置一样按 assetType 查询共用接口。
  String get ticker24h => '/ex/spot/market/public/ticker/24h';

  Map<String, dynamic> ticker24hQuery(
          {String? symbol, List<String>? symbols}) =>
      {
        'symbol': symbol,
        'symbols': symbols,
        'assetType': symbolAssetType,
      };

  String get balances => product == MSXSpotProduct.rwa
      ? '/ex/spot/balance/rwa/balances'
      : '/ex/spot/balance/balances';

  /// RWA 余额请求全部资产，不传筛选或折算法币；普通现货保留原参数。
  Map<String, dynamic>? balancesQuery({String? convert, String? currencies}) =>
      product == MSXSpotProduct.rwa
          ? null
          : {'convert': convert, 'currencies': currencies};
}
