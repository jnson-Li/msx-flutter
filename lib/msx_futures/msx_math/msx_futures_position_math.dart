import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'msx_futures_mark_risk.dart';
import 'msx_futures_exact_decimal.dart';
import 'msx_futures_risk_adapter.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/main.dart';
import 'package:rational/rational.dart';


/// 标注：
/// 若外部传入balance、allPositionList，则优先使用;
/// 否则使用合约的balance、allPositionList,
/// 跟单计算需要传入balance、allPositionList
class MSXFuturesPositionMath {
  MSXFuturesPositionMath(
      {required this.coinType,
      required this.position,
      MSXFuturesSymbolModel? symbolM,
      MSXFuturesBalanceModel? balance,
      List<MSXFuturesPositionModel>? allPositionList}) {
    _symbolM = symbolM ?? MSXFuturesDataCenter.getSymbolModel(
        coinType: MSXFuturesDataCenter.positionQuoteMarket(coinType, position) ?? coinType,
        symbol: position.symbol);
    balanceModel = balance;
    allPositions = allPositionList;
  }

  MSXKlineMarketType coinType;
  MSXFuturesPositionModel position;
  late MSXFuturesSymbolModel _symbolM;
  MSXFuturesBalanceModel? balanceModel;
  List<MSXFuturesPositionModel>? allPositions;

  /// 计算盈亏平衡价
  /// 开多：
  /// 盈亏平衡价=(开仓手续费+已平仓手续费-资金费用-已平仓收益+剩余持仓数量*开仓价格)/((1-Taker手续费) * 剩余持仓数量)
  /// 开空：
  /// 盈亏平衡价=(剩余持仓数量*开仓价格-(开仓手续费+已平仓手续费)+已平仓收益+资金费用)/((Taker手续费+1) * 剩余持仓数量)
  String mathBreaevenPrice(String takerFee) {
    final isLong = position.isLong;
    final size = position.positionSize.decimal * _symbolM.tradeContractSize.decimal;
    final fee = (takerFee == '0'
        ? (MSXFuturesMarketDataRepository.instance.symbol(coinType, position.symbol) ??
            _symbolM).tradeTakerFee
        : takerFee).decimal;
    final cost = position.totalFee.abs() - position.totalFundFee - position.closeProfit;
    final entryValue = size * position.entryPrice.decimal;
    final denominator = size * (isLong ? Decimal.one - fee : Decimal.one + fee);
    if (denominator == Decimal.zero) return '0';

    // 按方向在最终价格档位上取整，避免中间除法把边界推进一个最小价格单位。
    final numerator = isLong ? entryValue + cost : entryValue - cost;
    final scale = _symbolM.pricePrecision;
    final tickFactor = BigInt.from(10).pow(scale);
    final result = numerator.toRational() / denominator.toRational();
    final scaled = result * Rational(tickFactor);
    final units = isLong ? scaled.ceil() : scaled.floor();
    return Decimal.fromBigInt(units).shift(-scale).toString()
        .toDecimalString(scale: scale) ?? '0';
  }

  /// 当前持仓价值所在档位的维持保证金率
  String mathMaintainMarginsRate() {
    final risk = _riskPosition;
    return risk.valid ? MSXFuturesMarkRisk.decimalText(risk.rate(risk.mark)) : "--";
  }

  /// 计算收益率： 浮动盈亏 / 仓位保证金
  String mathProfitRate({bool isMathOwn = false}) {
    String floatProfit = mathFloatProfit(isMathOwn: isMathOwn);
    String positionMargins = position.isolatedMargin;
    Decimal res = floatProfit.decimal.divideExact(positionMargins.decimal);
    return res.toString();
  }

  /// 计算维持保证金
  String mathMaintainMargins() {
    if (position.isIsolated) {
      return _mathMaintainMargins_isolated();
    } else {
      return mathMaintainMargins_cross();
    }
  }

  /// 计算浮动盈亏
  String mathFloatProfit({
    bool isMathOwn = false,
    bool isContainOwn = false,
    MSXJCCoinSelectedPrice? priceType,
  }) {
    if (position.isIsolated || isMathOwn) {
      return mathFloatProfit_isolated(priceType: priceType);
    } else {
      return mathFloatProfit_cross(
        isContainOwn: isContainOwn,
        priceType: priceType,
      );
    }
  }

  /// 计算强平价格
  String mathForcePrice({Decimal? margins}) {
    if (position.isIsolated) {
      return _mathForcePrice_isolated(margins);
    } else {
      return _mathForcePrice_cross();
    }
  }

  /// 计算单个逐仓可手动减少保证金
  /// isMinPNL min[ PNL(标记价格)，PNL(最新价格) ]
  String mathIsolatedCanReducedMargins({bool? isMinPNL}) {
    if (!_riskPosition.valid || position.leverage <= 0) return '0';
    final isolatedMargin = position.isolatedMargin;
    final markPnl = Decimal.tryParse(
        mathFloatProfit_isolated(priceType: MSXJCCoinSelectedPrice.MARK));
    if (markPnl == null) return '0';
    var floatProfit = markPnl;
    if (isMinPNL == true) {
      final latestPnl = Decimal.tryParse(
          mathFloatProfit_isolated(priceType: MSXJCCoinSelectedPrice.NEW));
      if (latestPnl == null) return '0';
      floatProfit = MSXDecimalEx.min(markPnl, latestPnl);
    }

    // 可减少额度取浮动保证金与计入浮亏后的较小值。
    final startMargins = _getMinPositionMargin();
    final floatMargins = isolatedMargin.decimal - startMargins;
    final res =
        MSXDecimalEx.max(0.decimal, MSXDecimalEx.min(floatMargins, floatMargins + floatProfit));
    return res.toString();
  }

  /// 逐仓仓位可划转（减少）保证金，按标记价口径，仅适用于 U 本位（含 RWA U 本位）：
  /// Max(0, Min(隔离保证金 - 维持保证金,
  ///            隔离保证金 + 标记价未实现盈亏 - 标记价 * |持仓数量| / 杠杆))
  /// 持仓数量 = 张数 * 合约面值；初始保证金率 = 1 / 杠杆。
  /// 标记价、风险档位、杠杆或保证金未就绪，以及币本位时返回 '0'，不放大可减少额度。
  String mathIsolatedTransferableMargins() {
    final risk = _riskPosition;
    if (!_isUBased || !risk.valid || position.leverage <= 0) return '0';
    final isolated = Decimal.tryParse(position.isolatedMargin)?.toRational();
    if (isolated == null) return '0';
    // 两个上限均以同一标记价计算，避免与最新价混用。
    final maintenanceLimit = isolated - risk.maintenance(risk.mark);
    final initialMargin = risk.value(risk.mark) / Rational.fromInt(position.leverage);
    final initialLimit = isolated + risk.pnl(risk.mark) - initialMargin;
    final limit = maintenanceLimit < initialLimit ? maintenanceLimit : initialLimit;
    if (limit <= Rational.zero) return '0';
    return MSXFuturesMarkRisk.decimalText(limit);
  }

  /// 计算最低仓位保证金
  Decimal _getMinPositionMargin() {
    final risk = _riskPosition;
    final fee = _symbolM.liquidationFee.decimal.toRational();
    if (!risk.valid || fee < Rational.zero || fee >= Rational.one) {
      return position.isolatedMargin.decimal;
    }
    // 沿用原有距开仓价 2% 的减保证金限制和手续费缓冲，
    // 但维持保证金必须在该保护价格处重新计算，反向合约也按倒数价格计算盈亏。
    final offset = Decimal.parse(position.isLong ? '0.98' : '1.02').toRational();
    final feeFactor = position.isLong ? Rational.one + fee : Rational.one - fee;
    final protectedPrice = _isUBased
        ? risk.entry * offset / feeFactor : risk.entry * offset * feeFactor;
    final minimum = risk.maintenance(protectedPrice) - risk.pnl(protectedPrice);
    final initial =
        position.startMargins(isUBased: _isUBased, par: _par.toString()).decimal;
    return MSXDecimalEx.max(MSXFuturesMarkRisk.decimalText(minimum).decimal, initial);
  }

  /// 计算保证金比率
  String mathMarginsRate({bool exact = false}) {
    // 保证金率属于风控数据，固定使用标记价，与盈亏展示价格选择解耦。
    final risks = position.isIsolated ? [_riskPosition] : _crossRiskPositions();
    if (risks == null || risks.any((p) => !p.valid)) return "--";
    final profit = MSXFuturesMarkRisk.decimalText(
        risks.fold(Rational.zero, (sum, p) => sum + p.pnl(p.mark)));
    final maintainMargins = mathMaintainMargins();
    if (maintainMargins == "--") return "--";

    if (position.isIsolated) {
      /*
         逐仓：每个仓位的保证金率独立计算
         1.保证金余额=逐仓保证金+逐仓未实现盈亏
         2.维持保证金=仓位名义价值*维持保证金率（风险档位）
         3.保证金比率=维持保证金/保证金余额
         */
      final a = position.isolatedMargin.decimal + profit.decimal;
      if (a <= Decimal.zero) return "1";
      final rate = exact
          ? maintainMargins.decimal.divideExact(a)
          : maintainMargins.decimal | a;
      return rate.toString();
    } else {
      /*
         全仓：所有全仓的保证金率相同
         1.保证金余额=钱包余额-逐仓保证金-挂单冻结保证金+全仓未实现盈亏
         2.维持保证金=仓位名义价值*维持保证金率（风险档位）
         3.保证金比率=所有全仓维持保证金/保证金余额
         */
      // MSXFuturesBalanceModel? balanceM = MSXFuturesDataCenter.getUserBalance(coinType: coinType, coin: _symbolM.coinUnit);

      final balanceM = _balanceM;
      if (balanceM == null) {
        return "0";
      }
      final availableBalance = balanceM.walletBalance.decimal -
          balanceM.isolatedMargin.decimal -
          balanceM.openOrderMarginFrozen.decimal;
      final dex = availableBalance + profit.decimal;
      if (dex <= Decimal.zero) return "1";
      final rate = exact
          ? maintainMargins.decimal.divideExact(dex)
          : maintainMargins.decimal | dex;
      return rate.toString();
    }
  }
}

/// Private
extension MSXFuturesPositionMathEx on MSXFuturesPositionMath {
  MSXMarkRiskPosition get _riskPosition => MSXFuturesRiskAdapter.position(
      coinType: coinType, position: position, symbol: _symbolM);

  List<MSXMarkRiskPosition>? _crossRiskPositions({bool skipUnconfigured = false}) =>
      MSXFuturesRiskAdapter.crossPositions(
          coinType: coinType,
          symbol: _symbolM,
          welfareAccount: position.welfareAccount,
          positions: _allPositionList,
          skipUnconfigured: skipUnconfigured);

  List<MSXFuturesPositionModel> get _allPositionList {
    if (allPositions != null) {
      return allPositions ?? [];
    }
    return kGlobalRef.read(futuresStateProvider(type: coinType)).allPositionList;
  }

  MSXFuturesBalanceModel? get _balanceM {
    if (balanceModel != null) {
      return balanceModel;
    }
    return MSXFuturesDataCenter.getUserBalance(coinType: coinType, coin: _symbolM.coinUnit);
  }

  bool get _isUBased => _symbolM.isUBased;

  Decimal get _par => _symbolM.contractSizeString.decimal;

  Decimal get _zhang => position.positionSize.decimal;

  Decimal get _entryPrice => position.entryPrice.decimal;

  /// 计算维持保证金(逐仓)
  String _mathMaintainMargins_isolated() {
    final risk = _riskPosition;
    return risk.valid ? MSXFuturesMarkRisk.decimalText(risk.maintenance(risk.mark)) : "--";
  }

  /// 全仓维持保证金按各合约当前标记价汇总，缺失行情或档位时不返回零风险。
  /// 仅可用余额估算可设置跳过无法归类的历史仓位；其他调用保持未知保护。
  String mathMaintainMargins_cross({bool skipUnconfiguredPositions = false}) {
    final margin = crossMaintenanceMargin(
        skipUnconfiguredPositions: skipUnconfiguredPositions);
    return margin == null ? '--' : MSXFuturesMarkRisk.decimalText(margin);
  }

  Rational? crossMaintenanceMargin({bool skipUnconfiguredPositions = false}) {
    final risks = _crossRiskPositions(skipUnconfigured: skipUnconfiguredPositions);
    if (risks == null || risks.any((p) => !p.valid)) return null;
    return risks.fold<Rational>(
        Rational.zero, (sum, p) => sum + p.maintenance(p.mark));
  }

  /// 维持保证金未知时记录公开币对与校验原因，避免将配置异常误判为账户没钱。
  String crossRiskInputIssues({bool skipUnconfiguredPositions = false}) {
    final risks = _crossRiskPositions(skipUnconfigured: skipUnconfiguredPositions);
    if (risks == null) return 'symbol_config_missing';
    return risks.where((p) => !p.valid)
        .map((p) => '${p.symbol}:${p.validationIssue}').join(',');
  }

  /// 计算单个仓位浮动盈亏
  String mathFloatProfit_isolated(
      {Decimal? zhang, MSXJCCoinSelectedPrice? priceType, Decimal? inputPrice}) {
    final zhang0 = zhang ?? _zhang;
    final isLong = position.isLong;
    final market = inputPrice == null
        ? MSXFuturesDataCenter.positionQuoteMarket(coinType, position) : null;
    final price = inputPrice ?? (market == null ? Decimal.zero
        : MSXFuturesDataCenter.getMathPrice(
            coinType: market, symbol: _symbolM.symbol, priceType: priceType).decimal);
    if (price <= Decimal.zero) return '--';
    final quantity = zhang0 * _par;
    if (_isUBased) {
      return (quantity * (isLong ? price - _entryPrice : _entryPrice - price))
          .toString();
    }
    if (_entryPrice <= Decimal.zero || price <= Decimal.zero) return '--';
    final change = _inversePrice(_entryPrice) - _inversePrice(price);
    return MSXFuturesMarkRisk.decimalText(
        quantity.toRational() * (isLong ? change : -change));
  }

  Rational _inversePrice(Decimal price) =>
      Rational.one / price.toRational();

  /// 计算浮动盈亏(全仓)
  /// isContainOwn 全仓计算中是否包含自身合约
  String mathFloatProfit_cross({bool? isContainOwn, MSXJCCoinSelectedPrice? priceType}) {
    var res = Rational.zero;
    final isUBased = _symbolM.isUBased;
    final baseCoin = _symbolM.baseCoin;
    final contractType = _symbolM.contractType;
    final symbol = _symbolM.symbol;

    for (MSXFuturesPositionModel m in _allPositionList) {
      if (m.positionSize.decimal <= 0.decimal) {
        continue;
      }
      if (m.isIsolated) {
        continue;
      }
      if (isUBased) {
        if (isContainOwn == false && m.symbol == symbol &&
            MSXFuturesDataCenter.positionQuoteMarket(coinType, m) ==
                (MSXFuturesDataCenter.positionQuoteMarket(coinType, position) ?? coinType)) {
          continue;
        }
      } else {
        if (m.symbol.contains(baseCoin) == false) {
          continue;
        }
        if (isContainOwn == false && m.contractType == contractType) {
          continue;
        }
      }
      final market = MSXFuturesDataCenter.positionQuoteMarket(coinType, m);
      if (market == null) return '--';
      final symbolM = MSXFuturesDataCenter.findSymbolModel(coinType: market, symbol: m.symbol);
      if (symbolM == null) return '--';
      final price = MSXFuturesDataCenter.getMathPrice(
          coinType: market, symbol: symbolM.symbol, priceType: priceType);
      final mark = price.decimal;
      final entry = m.entryPrice.decimal;
      if (mark <= Decimal.zero) return '--';
      if (!isUBased && entry <= Decimal.zero) continue;
      final quantity = (m.positionSize.decimal * symbolM.tradeContractSize.decimal).toRational();
      final change = isUBased
          ? (mark - entry).toRational()
          : _inversePrice(entry) - _inversePrice(mark);
      res += quantity * (m.isLong ? change : -change);
    }
    return MSXFuturesMarkRisk.decimalText(res);
  }

  String mathMinPNL_cross({bool? isContainOwn, bool skipUnconfiguredPositions = false}) {
    final pnl = crossUnrealizedPnl(
      isContainOwn: isContainOwn,
      skipUnconfiguredPositions: skipUnconfiguredPositions,
    );
    return pnl == null ? '--' : MSXFuturesMarkRisk.decimalText(pnl);
  }

  Rational? crossUnrealizedPnl({
    bool? isContainOwn,
    bool skipUnconfiguredPositions = false,
  }) {
    // 可用余额仅汇总同一结算账户的全仓盈亏；缺价不能按价格零计算虚假亏损。
    // 普通合约与 RWA 合约统一只按标记价计算未实现盈亏，不再与最新价盈亏取较小值；
    // 标记价缺失或非法时返回 '--'，由调用方按未知处理。
    // 可用余额调用方在配置完整加载后可跳过列表外的下架仓位；其他风险计算仍保留未知保护。
    var res = Rational.zero;
    final isUBased = _symbolM.isUBased;
    final baseCoin = _symbolM.baseCoin;
    final contractType = _symbolM.contractType;
    final symbol = _symbolM.symbol;

    for (MSXFuturesPositionModel m in _allPositionList) {
      if (m.positionSize.decimal <= 0.decimal) {
        continue;
      }
      if (m.isIsolated) {
        continue;
      }
      if (m.welfareAccount != position.welfareAccount) continue;
      if (isUBased) {
        if (isContainOwn == false && m.symbol == symbol &&
            MSXFuturesDataCenter.positionQuoteMarket(coinType, m) ==
                (MSXFuturesDataCenter.positionQuoteMarket(coinType, position) ?? coinType)) {
          continue;
        }
      } else {
        if (m.symbol.contains(baseCoin) == false) {
          continue;
        }
        if (isContainOwn == false && m.contractType == contractType) {
          continue;
        }
      }
      final market = MSXFuturesDataCenter.positionQuoteMarket(coinType, m);
      final symbolM = market == null ? null
          : MSXFuturesDataCenter.findSymbolModel(coinType: market, symbol: m.symbol);
      // 两类都有同名时，缺少品种的旧仓位仍然影响可用余额，不能当作已下架。
      if (market == null || symbolM == null || symbolM.coinUnit.isEmpty) {
        final hasContract = market == null &&
            MSXFuturesDataCenter.getSymbolModel(coinType: coinType, symbol: m.symbol).symbol.isNotEmpty;
        if (skipUnconfiguredPositions && !hasContract) continue;
        return null;
      }
      if (symbolM.coinUnit != _symbolM.coinUnit) continue;
      final markPrice = MSXFuturesDataCenter.getMathPrice(
          coinType: market, symbol: symbolM.symbol, priceType: MSXJCCoinSelectedPrice.MARK);
      final par = symbolM.tradeContractSize.decimal;
      if (par <= Decimal.zero ||
          (Decimal.tryParse(markPrice) ?? Decimal.zero) <= Decimal.zero ||
          m.entryPrice.decimal <= Decimal.zero) {
        return null;
      }
      final quantity = (m.positionSize.decimal * par).toRational();
      final entry = m.entryPrice.decimal;
      Rational pnl(Decimal price) {
        final change = isUBased
            ? (price - entry).toRational()
            : _inversePrice(entry) - _inversePrice(price);
        return quantity * (m.isLong ? change : -change);
      }

      // 只取标记价盈亏，最新价变化不影响可用余额。
      res += pnl(markPrice.decimal);
    }

    return res;
  }

  /// 求解强平时的标记价格和风险档位，不能把当前维持保证金当作常数。
  String _mathForcePrice_isolated(Decimal? margins) {
    final result = MSXFuturesMarkRisk.liquidation(
        positions: [_riskPosition], symbol: _symbolM.symbol,
        balance: margins ?? position.isolatedMargin.decimal);
    return result?.format(_symbolM.pricePrecision) ?? "--";
  }

  /// 全仓同时计入目标合约的多空仓位，其他合约按当前标记价计入盈亏和维持保证金。
  String _mathForcePrice_cross() {
    final balance = _balanceM;
    final risks = _crossRiskPositions();
    if (balance == null || risks == null) return "--";
    final result = MSXFuturesMarkRisk.liquidation(
        positions: risks, symbol: _symbolM.symbol,
        contractKey: MSXFuturesRiskAdapter.contractKey(
            MSXFuturesDataCenter.positionQuoteMarket(coinType, position) ?? coinType,
            _symbolM.symbol),
        balance: balance.walletBalance.decimal - balance.isolatedMargin.decimal -
            balance.openOrderMarginFrozen.decimal);
    return result?.format(_symbolM.pricePrecision) ?? "--";
  }
}
