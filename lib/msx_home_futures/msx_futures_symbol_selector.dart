import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// 抽屉主列表承载永续合约；RWA 没有传统永续类型，按有效展示状态纳入同一列表。
bool isFuturesDrawerPrimarySymbol(
  MSXKlineMarketType type,
  MSXFuturesSymbolModel symbol,
) =>
    symbol.isDisplay == true &&
    (type == MSXKlineMarketType.rwaFutures || symbol.isPerpetual);

/// RWA 只恢复仍可展示的缓存币对，否则按接口顺序取首个可展示币对；全部隐藏时不回退。
MSXFuturesSymbolModel? selectDefaultRwaFuturesSymbol(
  List<MSXFuturesSymbolModel> symbols, {
  String? cachedSymbol,
}) {
  MSXFuturesSymbolModel? firstVisible;
  for (final symbol in symbols) {
    if (!symbol.isDisplay) continue;
    firstVisible ??= symbol;
    if (symbol.symbol == cachedSymbol) return symbol;
  }
  return firstVisible;
}
