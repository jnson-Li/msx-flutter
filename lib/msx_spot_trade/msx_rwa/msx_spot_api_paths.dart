import 'msx_spot_product.dart';

/// 现货与 RWA 共用订单、余额和行情路径；产品仅区分查询参数和页面配置。
class MSXSpotApiPaths {
  const MSXSpotApiPaths(this.product);

  final MSXSpotProduct product;

  String get orderBase => '/ex/spot/order';

  String order(String resource) => '$orderBase/$resource';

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

  String get balances => '/ex/spot/balance/balances';

  /// RWA 余额请求全部资产，不传筛选或折算法币；普通现货保留原参数。
  Map<String, dynamic>? balancesQuery({String? convert, String? currencies}) =>
      product == MSXSpotProduct.rwa
          ? null
          : {'convert': convert, 'currencies': currencies};
}
