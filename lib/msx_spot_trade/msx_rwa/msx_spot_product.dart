import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

/// Tab 身份独立于服务端业务类型；两个入口的 bizType 均为 SPOT。
/// HTTP 路径由 product 选择，页面布局和数据模型共用。
enum MSXSpotProduct {
  spot,
  rwa;

  MSXBizType get apiBizType => MSXBizType.spot;
  String get controllerTag => 'spot-product-$name';

  /// RWA 不指定固定默认币对，恢复上次选择或按配置顺序选首个可用市场。
  String get defaultSymbol => this == MSXSpotProduct.rwa ? '' : 'btc_usdt';

  bool acceptsTradeEvent(MSXSpotProduct target) => this == target;

  /// 交易路由查询参数。币币不带这个值，RWA 现货用 `rwa`。
  String get tradeQuery => this == MSXSpotProduct.rwa ? 'rwa' : 'spot';

  /// 私有余额推送共用连接，按 z 字段隔离币币与 RWA 页面。
  bool acceptsBalanceCategory(String? category) =>
      category == (this == MSXSpotProduct.rwa ? 'RWA_SPOT' : 'SPOT');

  /// 私有订单按 bt 分栏，不依赖可能尚未加载的交易对配置。
  bool acceptsOrderCategory(String? category) =>
      category == (this == MSXSpotProduct.rwa ? 'RWA_SPOT' : 'SPOT');

  /// 下单区仅响应本栏、当前交易对两种币的余额推送。
  bool acceptsBalanceForPair({
    required String? category,
    required String? currency,
    required String? baseCurrency,
    required String? quoteCurrency,
  }) {
    if (!acceptsBalanceCategory(category) ||
        currency == null ||
        currency.isEmpty) {
      return false;
    }
    return currency == baseCurrency || currency == quoteCurrency;
  }
}

/// 现货交易路由里的 product 参数。缺省和未知值都回到币币，避免误进 RWA。
MSXSpotProduct msxSpotProductFromTradeQuery(String? product) {
  return product == MSXSpotProduct.rwa.tradeQuery
      ? MSXSpotProduct.rwa
      : MSXSpotProduct.spot;
}
