import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

/// Tab 身份独立于服务端业务类型；两个入口的 bizType 均为 SPOT。
/// HTTP 路径与 WS 账户类别共用，product 保留页面与交易对配置的区分。
enum MSXSpotProduct {
  spot,
  rwa;

  MSXBizType get apiBizType => MSXBizType.spot;
  String get controllerTag => 'spot-product-$name';

  String get defaultSymbol =>
      this == MSXSpotProduct.rwa ? 'aapl_usdt' : 'btc_usdt';

  bool acceptsTradeEvent(MSXSpotProduct target) => this == target;

  /// 交易路由查询参数。币币不带这个值，RWA 现货用 `rwa`。
  String get tradeQuery => this == MSXSpotProduct.rwa ? 'rwa' : 'spot';

  /// 币币与 RWA 共用现货账户，均接收 z=SPOT 的余额推送。
  bool acceptsBalanceCategory(String? category) =>
      category == 'SPOT';

  /// 币币与 RWA 均接收 bt=SPOT 的订单推送，交易对由业务上层筛选。
  bool acceptsOrderCategory(String? category) =>
      category == 'SPOT';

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
