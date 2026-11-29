import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'msx_futures_mark_risk.dart';

/// 将行情和服务端风险档位转换为纯计算输入；风险链路始终使用标记价。
class MSXFuturesRiskAdapter {
  static String contractKey(MSXKlineMarketType market, String symbol) =>
      '${market.name}:${symbol.trim().toLowerCase()}';

  static MSXMarkRiskPosition position({
    required MSXKlineMarketType coinType,
    required MSXFuturesPositionModel position,
    required MSXFuturesSymbolModel symbol,
    Decimal? referencePrice,
  }) {
    final market = MSXFuturesDataCenter.positionQuoteMarket(coinType, position);
    return MSXMarkRiskPosition(
        symbol: symbol.symbol,
        contractKey: market == null ? null : contractKey(market, symbol.symbol),
        isLinear: symbol.isUBased,
        isLong: position.isLong,
        quantity: position.positionSize.decimal * symbol.contractSizeString.decimal,
        entry: position.entryPrice.decimal,
        mark: referencePrice ?? (market == null
            ? Decimal.zero
            : MSXFuturesDataCenter.getMathPrice(
                coinType: market, symbol: symbol.symbol,
                priceType: MSXJCCoinSelectedPrice.MARK).decimal),
        tiers: (market == null
            ? <MSXFuturesLeverageModel>[]
            : MSXFuturesDataCenter.getLeverList(coinType: market, symbol: symbol.symbol))
            .map((t) => MSXMarkRiskTier(
                Decimal.tryParse(t.maxNominalValue) ?? Decimal.zero,
                Decimal.tryParse(t.maintMarginRate) ?? -Decimal.one))
            .toList(),
      );
  }

  /// 全仓仅共享同一结算币种、同一普通/体验金账户的资产，忽略零持仓。
  /// 默认遇到配置缺失返回 null；仅可用余额调用方可选择跳过无法归类的旧仓位，
  /// 且须先经 MSXFuturesDataCenter.canSkipUnconfiguredPositions 确认配置已完整加载。
  static List<MSXMarkRiskPosition>? crossPositions({
    required MSXKlineMarketType coinType,
    required MSXFuturesSymbolModel symbol,
    required bool welfareAccount,
    required List<MSXFuturesPositionModel> positions,
    bool skipUnconfigured = false,
  }) {
    final result = <MSXMarkRiskPosition>[];
    for (final p in positions) {
      if (p.isIsolated ||
          p.positionSize.decimal <= Decimal.zero ||
          p.welfareAccount != welfareAccount) {
        continue;
      }
      final market = MSXFuturesDataCenter.positionQuoteMarket(coinType, p);
      final config = market == null ? null
          : market == coinType && p.symbol == symbol.symbol
              ? symbol
              : MSXFuturesDataCenter.findSymbolModel(coinType: market, symbol: p.symbol);
      if (config == null || config.symbol.isEmpty || config.coinUnit.isEmpty) {
        if (skipUnconfigured && market == null &&
            MSXFuturesDataCenter.getSymbolModel(coinType: coinType, symbol: p.symbol).symbol.isEmpty) {
          continue;
        }
        if (skipUnconfigured && market != null) continue;
        return null;
      }
      if (config.coinUnit != symbol.coinUnit ||
          config.isUBased != symbol.isUBased) {
        continue;
      }
      result.add(position(coinType: coinType, position: p, symbol: config));
    }
    return result;
  }
}
