import 'package:msx/msx_futures/msx_models/msx_futures_position_model.dart';
import 'package:msx/msx_futures/msx_models/msx_rwa_contract_types.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

MSXKlineMarketType? futuresPositionMarket(
  MSXFuturesPositionModel position, {
  required MSXKlineMarketType tab,
  required bool Function(MSXKlineMarketType market, String symbol) contains,
}) {
  if (tab.accountAssetType == null) return tab;
  const ordinary = MSXKlineMarketType.uType;
  const rwa = MSXKlineMarketType.rwaFutures;
  final assetType = futuresPositionAssetType(position);
  if (assetType == 0) return ordinary;
  if (assetType == 1) return rwa;
  final inRwa = contains(rwa, position.symbol);
  final inOrdinary = contains(ordinary, position.symbol);
  if (inRwa == inOrdinary) return null;
  return inRwa ? rwa : ordinary;
}

int? futuresPositionAssetType(MSXFuturesPositionModel position) {
  if (position.assetType == 0 || position.assetType == 1) return position.assetType;
  if (position.stockType == MSXStockType.rwa) return 1;
  if (position.stockType == MSXStockType.crypto) return 0;
  return null;
}

String futuresPositionKey(MSXFuturesPositionModel position) =>
    '${futuresPositionAssetType(position)}|${position.symbol.toLowerCase()}|'
    '${position.positionSide}|${position.welfareAccount}';

class FuturesPositionTarget {
  const FuturesPositionTarget(this.symbol, this.market, this.positionSide,
      {required this.welfareAccount});

  final String symbol;
  final MSXKlineMarketType? market;
  final String positionSide;
  final bool welfareAccount;

  @override
  bool operator ==(Object other) =>
      other is FuturesPositionTarget &&
      symbol == other.symbol &&
      market == other.market &&
      positionSide == other.positionSide &&
      welfareAccount == other.welfareAccount;

  @override
  int get hashCode => Object.hash(symbol, market, positionSide, welfareAccount);
}
