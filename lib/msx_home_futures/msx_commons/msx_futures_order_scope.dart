import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_order_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

MSXKlineMarketType? futuresOrderMarket(
  MSXFuturesOrderModel order,
  MSXKlineMarketType pageMarket,
  bool Function(MSXKlineMarketType, String) contains,
) => futuresContractMarket(order.assetType, order.symbol, pageMarket, contains);

MSXKlineMarketType? futuresContractMarket(
  int? assetType,
  String? symbol,
  MSXKlineMarketType pageMarket,
  bool Function(MSXKlineMarketType, String) contains,
) {
  if (pageMarket.accountAssetType == null) return pageMarket;
  const ordinary = MSXKlineMarketType.uType;
  const rwa = MSXKlineMarketType.rwaFutures;
  if (assetType == 0) return ordinary;
  if (assetType == 1) return rwa;
  if (symbol == null || symbol.trim().isEmpty) return null;
  final normal = contains(ordinary, symbol);
  final stock = contains(rwa, symbol);
  if (normal == stock) return null;
  return normal ? ordinary : rwa;
}

/// 后端约定同一张数据库表内，普通合约和 RWA 合约的订单号唯一。
/// 各委托类型使用各自的编号字段，列表合并时保留委托类型作为身份的一部分。
String futuresOrderId(
    MSXFuturesOrderModel order, MSXFuturesEntrustTabType kind) {
  switch (kind) {
    case MSXFuturesEntrustTabType.stopPL:
      return order.profitId;
    case MSXFuturesEntrustTabType.tracking:
      return order.trackId;
    case MSXFuturesEntrustTabType.plan:
      return order.entrustId.isNotEmpty ? order.entrustId : order.id.toString();
    default:
      return order.id.toString();
  }
}

String futuresOrderKey(
        MSXFuturesOrderModel order, MSXFuturesEntrustTabType kind) =>
    '${order.assetType}|${kind.name}|${order.symbol.toLowerCase()}|${futuresOrderId(order, kind)}';

/// 防御异常回包或本地缓存出现的编号冲突，避免只按编号提交到不明确的目标。
bool hasFuturesOrderIdCollision(
  MSXFuturesOrderModel target,
  MSXFuturesEntrustTabType kind,
  Iterable<MSXFuturesOrderModel> orders,
) {
  final shared = kind == MSXFuturesEntrustTabType.limit ||
      kind == MSXFuturesEntrustTabType.plan;
  return orders.any((order) =>
      (shared || order.assetType == target.assetType) &&
      futuresOrderKey(order, kind) != futuresOrderKey(target, kind) &&
      futuresOrderId(order, kind) == futuresOrderId(target, kind));
}

bool futuresOrderMatchesSymbol(
  MSXFuturesOrderModel order,
  String? symbol,
  MSXKlineMarketType market,
) =>
    symbol == null ||
    (order.symbol.toLowerCase() == symbol.toLowerCase() &&
        (market.accountAssetType == null ||
            order.assetType == market.accountAssetType));
