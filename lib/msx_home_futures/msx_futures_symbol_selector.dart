import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// 抽屉主列表承载永续合约；RWA 没有传统永续类型，按有效展示状态纳入同一列表。
bool isFuturesDrawerPrimarySymbol(
  MSXKlineMarketType type,
  MSXFuturesSymbolModel symbol,
) =>
    symbol.isDisplay == true &&
    (type == MSXKlineMarketType.rwaFutures || symbol.isPerpetual);

// 仅用于识别默认标的，兼容接口的大小写和分隔符，不改写返回的协议 symbol。
final _preferredRwaFuturesSymbol =
    RegExp(r'^aapl(?:_|-)?usdt$', caseSensitive: false);

/// RWA 优先恢复可展示的历史选择；无有效缓存时选 AAPL/USDT，再取首个可展示币对。
/// 配置完整性由调用方预先过滤；全部隐藏时不回退到隐藏币对或普通合约 BTC。
MSXFuturesSymbolModel? selectDefaultRwaFuturesSymbol(
  List<MSXFuturesSymbolModel> symbols, {
  String? cachedSymbol,
}) {
  MSXFuturesSymbolModel? firstVisible;
  MSXFuturesSymbolModel? preferred;
  for (final symbol in symbols) {
    if (!symbol.isDisplay) continue;
    firstVisible ??= symbol;
    if (symbol.symbol == cachedSymbol) return symbol;
    if (_preferredRwaFuturesSymbol.hasMatch(symbol.symbol)) {
      preferred ??= symbol;
    }
  }
  return preferred ?? firstVisible;
}
