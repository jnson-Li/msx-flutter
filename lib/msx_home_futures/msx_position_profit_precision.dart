import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// Returns the currency precision used for a position's unrealized PnL.
/// RWA futures settle in the quote currency, like U-margined futures.
int? futuresPositionProfitPrecision({
  required MSXKlineMarketType market,
  required int quotePrecision,
  required int basePrecision,
}) {
  switch (market) {
    case MSXKlineMarketType.uType:
    case MSXKlineMarketType.simUType:
    case MSXKlineMarketType.forceType:
    case MSXKlineMarketType.deUType:
    case MSXKlineMarketType.rwaFutures:
      return quotePrecision;
    case MSXKlineMarketType.cType:
    case MSXKlineMarketType.simCType:
    case MSXKlineMarketType.deCType:
      return basePrecision;
    default:
      return null;
  }
}
