import 'package:flutter/foundation.dart';
import 'package:rational/rational.dart';

import 'msx_futures_mark_risk.dart';
import 'msx_futures_risk_adapter.dart';
import 'package:msx/main.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// 下单区预估强平价格计算
class MSXFuturesLiquidatePriceMath {
  static const _debugMsft =
      kDebugMode && bool.fromEnvironment('MSX_MSFT_LIQ_DEBUG');
  static final _lastDebugSnapshot = <String, String>{};
  static int _debugSnapshotNumber = 0;

  static bool shouldTrace(String symbol) =>
      _debugMsft && symbol.trim().toLowerCase() == 'msft_usdt';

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
  String mathLiquidatePrice({String? debugCachedEstimate}) {
    final trace = shouldTrace(symbolM.symbol);
    final confirmation = trace && debugCachedEstimate != null;
    // 表单会频繁重算，只在打开确认弹窗时记录提前返回的原因。
    String unavailable(String reason) {
      if (confirmation) {
        debugPrint('[MsftLiquidation] source=confirmation cached=$debugCachedEstimate '
            'side=${longShortType.value} reason=$reason');
      }
      return '--';
    }

    if (_state.orderSide == MSXPositionDirection.CLOSE) return unavailable('close_order');
    if (_inputZhang <= Decimal.zero) return unavailable('quantity_unavailable');
    final isMarket = _state.orderType == MSXFuturesOrderType.MARKET ||
        (_state.orderType == MSXFuturesOrderType.TRIGGER && _state.isPlanMarketPrice);
    final inputPrice = isMarket
        ? _state.latestTradeOrTickerPrice.decimal
        : _state.priceInputValue.decimal;
    if (inputPrice <= Decimal.zero) return unavailable('order_price_unavailable');
    if (costMargin < Decimal.zero) return unavailable('negative_cost_margin');
    final balance = MSXFuturesDataCenter.getUserBalance(coinType: coinType, coin: symbolM.coinUnit);
    if (balance == null) return unavailable('balance_missing');
    final wallet = balance.walletBalance.decimal;
    final isolatedMargin = balance.isolatedMargin.decimal;
    final frozenMargin = balance.openOrderMarginFrozen.decimal;
    final available = wallet - isolatedMargin - frozenMargin;
    if (available <= Decimal.zero) return unavailable('cross_balance_non_positive');
    final isolated = _state.getLeverType(longShortType) == MSXLeverageType.ISOLATED;
    final existing = position.positionSize.decimal > Decimal.zero &&
        position.isIsolated == isolated && !position.welfareAccount;
    final oldSize = existing ? position.positionSize.decimal : Decimal.zero;
    final size = oldSize + _inputZhang;
    if (oldSize > Decimal.zero && position.entryPrice.decimal <= Decimal.zero) {
      return unavailable('prior_entry_unavailable');
    }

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
      'assetType': coinType.accountAssetType,
      'positionSide': longShortType.isLong ? 'LONG' : 'SHORT',
      'positionType': isolated ? 'ISOLATED' : 'CROSSED',
      'positionSize': size.toString(),
      'entryPrice': MSXFuturesMarkRisk.decimalText(entry),
    });
    final risk = MSXFuturesRiskAdapter.position(
        coinType: coinType, position: merged, symbol: symbolM);
    if (isolated) {
      if (confirmation) return unavailable('isolated_order');
      final result = MSXFuturesMarkRisk.liquidation(
          positions: [risk], symbol: symbolM.symbol,
          balance: costMargin + (existing ? position.isolatedMargin.decimal : Decimal.zero));
      return result?.format(symbolM.pricePrecision) ?? "--";
    }

    final positions = _state.allPositionList.where((p) =>
        !(p.symbol == symbolM.symbol && p.isLong == longShortType.isLong &&
          MSXFuturesDataCenter.positionQuoteMarket(coinType, p) == coinType &&
          !p.isIsolated && !p.welfareAccount)).toList();
    positions.add(merged);
    final risks = MSXFuturesRiskAdapter.crossPositions(
        coinType: coinType, symbol: symbolM, welfareAccount: false, positions: positions);
    if (risks == null) return unavailable('cross_position_config_unavailable');
    final contractKey = MSXFuturesRiskAdapter.contractKey(coinType, symbolM.symbol);
    final result = MSXFuturesMarkRisk.liquidation(
        positions: risks, symbol: symbolM.symbol,
        contractKey: contractKey,
        balance: available);
    final estimate = result?.format(symbolM.pricePrecision) ?? "--";
    if (trace) {
      _logCrossSnapshot(
        risks: risks,
        contractKey: contractKey,
        balance: balance,
        wallet: wallet,
        isolatedMargin: isolatedMargin,
        frozenMargin: frozenMargin,
        available: available,
        oldSize: oldSize,
        inputPrice: inputPrice,
        merged: merged,
        estimate: estimate,
        debugCachedEstimate: debugCachedEstimate,
      );
    }
    return estimate;
  }

  void _logCrossSnapshot({
    required List<MSXMarkRiskPosition> risks,
    required String contractKey,
    required MSXFuturesBalanceModel balance,
    required Decimal wallet,
    required Decimal isolatedMargin,
    required Decimal frozenMargin,
    required Decimal available,
    required Decimal oldSize,
    required Decimal inputPrice,
    required MSXFuturesPositionModel merged,
    required String estimate,
    required String? debugCachedEstimate,
  }) {
    final targets = risks.where((p) => p.contractKey == contractKey).toList();
    // 合仓记录最后加入全仓清单，直接读取求解器收到的数量和标记价。
    final target = targets.lastOrNull;
    final source = debugCachedEstimate == null
        ? 'source=form'
        : 'source=confirmation cached=$debugCachedEstimate';
    final lines = [
      '$source market=${coinType.name} side=${longShortType.value} '
          'orderType=${_state.orderType.name} result=$estimate targetCount=${targets.length} '
          'reference=${target == null ? '-' : MSXFuturesMarkRisk.decimalText(target.mark)}',
      'coin=${symbolM.coinUnit} walletBalance=$wallet isolatedMargin=$isolatedMargin '
          'openOrderMarginFrozen=$frozenMargin crossBalance=$available '
          'isolatedMarginProvided=${balance.isolatedMargin.trim().isNotEmpty} '
          'openOrderMarginFrozenProvided=${balance.openOrderMarginFrozen.trim().isNotEmpty} '
          'availableBalanceBase=${Decimal.tryParse(balance.availableBalanceBase) ?? '--'} '
          'crossedMargin=${Decimal.tryParse(balance.crossedMargin) ?? '--'} '
          'longMarginMode=${_state.getLeverType(MSXLongShortDirection.LONG).name} '
          'shortMarginMode=${_state.getLeverType(MSXLongShortDirection.SHORT).name}',
      'orderContracts=$_inputZhang priorContracts=$oldSize '
          'mergedContracts=${merged.positionSize} face=${symbolM.contractSizeString.decimal} '
          'riskQuantity=${target == null ? '-' : MSXFuturesMarkRisk.decimalText(target.quantity)} '
          'orderPrice=$inputPrice priorEntry=${oldSize > Decimal.zero ? position.entryPrice.decimal : '-'} '
          'mergedEntry=${merged.entryPrice}',
    ];
    final invalid = risks.where((p) => !p.valid).toList();
    if (target == null || invalid.isNotEmpty) {
      for (final p in invalid) {
        lines.add('riskInput=${p.contractKey ?? p.symbol} issue=${p.validationIssue}');
      }
    } else {
      // 按求解器的目标合约范围排除本合约，再汇总其他仓位的实际贡献。
      var otherPnl = Rational.zero;
      var otherMaintenance = Rational.zero;
      for (final p in risks.where((p) => p.contractKey != contractKey)) {
        final pnl = p.pnl(p.mark);
        final maintenance = p.maintenance(p.mark);
        otherPnl += pnl;
        otherMaintenance += maintenance;
        lines.add('other=${p.contractKey ?? p.symbol} side=${p.isLong ? 'LONG' : 'SHORT'} '
            'mark=${MSXFuturesMarkRisk.decimalText(p.mark)} '
            'pnl=${MSXFuturesMarkRisk.decimalText(pnl)} '
            'maintenance=${MSXFuturesMarkRisk.decimalText(maintenance)}');
      }
      final effective = available.toRational() + otherPnl - otherMaintenance;
      lines.add('otherPnl=${MSXFuturesMarkRisk.decimalText(otherPnl)} '
          'otherMaintenance=${MSXFuturesMarkRisk.decimalText(otherMaintenance)} '
          'effectiveCrossBalance=${MSXFuturesMarkRisk.decimalText(effective)}');
    }
    final key = '${coinType.name}:${longShortType.name}';
    final snapshot = lines.join('\n');
    if (debugCachedEstimate == null) {
      if (_lastDebugSnapshot[key] == snapshot) return;
      _lastDebugSnapshot[key] = snapshot;
    }
    final number = ++_debugSnapshotNumber;
    for (final line in lines) {
      debugPrint('[MsftLiquidation][$number] $line');
    }
  }

  late Decimal _inputZhang;
}
