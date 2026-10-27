import 'msx_futures_mark_risk.dart';
import 'msx_futures_risk_adapter.dart';
import 'package:msx/main.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// 下单区预估强平价格计算
class MSXFuturesLiquidatePriceMath {
  MSXFuturesLiquidatePriceMath({
    required this.coinType,
    required this.longShortType,
    required this.symbolM,
    required this.position,
    required this.costMargin,
  }) {
    _state = kGlobalRef.read(futuresStateProvider(type: coinType));
    _inputZhang = _state.getZhang(longShortType);
  }
  MSXKlineMarketType coinType; // 市场类型
  MSXLongShortDirection longShortType; // 多空类型
  MSXFuturesPositionModel position; // 对应下单方向的仓位
  MSXFuturesSymbolModel symbolM; //交易对模型
  Decimal costMargin; // 下单开仓保证金

  late MSXFuturesState _state; // 下单数据
  // late bool _isHavePosition; // 是否有对应下单方向的仓位

  /// 下单价格只用于预计成交成本；维持保证金和强平边界由标记价模型计算。
  String mathLiquidatePrice() {
    if (_state.orderSide == MSXPositionDirection.CLOSE || _inputZhang <= Decimal.zero) return "--";
    final isMarket = _state.orderType == MSXFuturesOrderType.MARKET ||
        (_state.orderType == MSXFuturesOrderType.TRIGGER && _state.isPlanMarketPrice);
    final inputPrice = isMarket
        ? _state.latestTradeOrTickerPrice.decimal
        : _state.priceInputValue.decimal;
    if (inputPrice <= Decimal.zero || costMargin < Decimal.zero) return "--";
    final balance = MSXFuturesDataCenter.getUserBalance(coinType: coinType, coin: symbolM.coinUnit);
    if (balance == null) return "--";
    final available = balance.walletBalance.decimal - balance.isolatedMargin.decimal -
        balance.openOrderMarginFrozen.decimal;
    if (available <= Decimal.zero) return "--";
    final isolated = _state.getLeverType(longShortType) == MSXLeverageType.ISOLATED;
    final existing = position.positionSize.decimal > Decimal.zero &&
        position.isIsolated == isolated && !position.welfareAccount;
    final oldSize = existing ? position.positionSize.decimal : Decimal.zero;
    final size = oldSize + _inputZhang;
    if (oldSize > Decimal.zero && position.entryPrice.decimal <= Decimal.zero) return "--";

    // 同方向合仓后重新选择档位；正向为数量加权均价，反向为调和均价。
    final oldEntry = position.entryPrice.decimal.toRational();
    final newEntry = inputPrice.toRational();
    final oldQ = oldSize.toRational();
    final newQ = _inputZhang.toRational();
    final entry = oldSize == Decimal.zero ? newEntry : symbolM.isUBased
        ? (oldQ * oldEntry + newQ * newEntry) / (oldQ + newQ)
        : (oldQ + newQ) / (oldQ / oldEntry + newQ / newEntry);
    final merged = MSXFuturesPositionModel.fromMap({
      'symbol': symbolM.symbol,
      'positionSide': longShortType.isLong ? 'LONG' : 'SHORT',
      'positionType': isolated ? 'ISOLATED' : 'CROSSED',
      'positionSize': size.toString(),
      'entryPrice': MSXFuturesMarkRisk.decimalText(entry),
    });
    final risk = MSXFuturesRiskAdapter.position(
        coinType: coinType, position: merged, symbol: symbolM);
    if (isolated) {
      final result = MSXFuturesMarkRisk.liquidation(
          positions: [risk], symbol: symbolM.symbol,
          balance: costMargin + (existing ? position.isolatedMargin.decimal : Decimal.zero));
      return result?.format(symbolM.pricePrecision) ?? "--";
    }

    final positions = _state.allPositionList.where((p) =>
        !(p.symbol == symbolM.symbol && p.isLong == longShortType.isLong &&
          !p.isIsolated && !p.welfareAccount)).toList();
    positions.add(merged);
    final risks = MSXFuturesRiskAdapter.crossPositions(
        coinType: coinType, symbol: symbolM, welfareAccount: false, positions: positions);
    if (risks == null) return "--";
    final result = MSXFuturesMarkRisk.liquidation(
        positions: risks, symbol: symbolM.symbol,
        balance: available);
    return result?.format(symbolM.pricePrecision) ?? "--";
  }

  late Decimal _inputZhang;
}
