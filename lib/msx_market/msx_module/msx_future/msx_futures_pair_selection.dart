import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

class MSXFuturesPairSelection {
  const MSXFuturesPairSelection({
    required this.marketType,
    required this.symbolModel,
  });

  final MSXKlineMarketType marketType;
  final MSXFuturesSymbolModel symbolModel;

  factory MSXFuturesPairSelection.rwa(MSXFuturesSymbolModel symbolModel) =>
      MSXFuturesPairSelection(
        marketType: MSXKlineMarketType.rwaFutures,
        symbolModel: symbolModel,
      );
}
