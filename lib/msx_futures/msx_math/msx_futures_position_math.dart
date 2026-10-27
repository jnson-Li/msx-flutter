import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'msx_futures_mark_risk.dart';
import 'msx_futures_risk_adapter.dart';
import 'package:dartx/dartx.dart';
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
    _symbolM =
        symbolM ?? MSXFuturesDataCenter.getSymbolModel(coinType: coinType, symbol: position.symbol);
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
    final totalFee = position.totalFee.abs(); //开仓手续费+已平仓手续费
    final totalFundFee = position.totalFundFee; //资金费用
    final closeProfit = position.closeProfit; //已平仓收益
    final positionSize = position.positionSize.toDouble() * _symbolM.contractSize; //剩余持仓数量
    final entryPrice = position.entryPrice.toDouble(); //开仓均价

    final takerFeeValue = takerFee != '0'
        ? takerFee.toDouble()
        : MSXFuturesMarketDataRepository.instance.symbol(coinType, position.symbol)
                ?.takerFee ??
            0.0; //Taker手续费
    Rational result;
    if (isLong) {
      result = Decimal.parse(
              (totalFee - totalFundFee - closeProfit + (positionSize * entryPrice)).toString()) /
          Decimal.parse(((1 - takerFeeValue) * positionSize).toString());
    } else {
      result = Decimal.parse(
              ((positionSize * entryPrice) - totalFee + closeProfit + totalFundFee).toString()) /
          Decimal.parse(((takerFeeValue + 1) * positionSize).toString());
    }
    return result.toDouble().toDecimalString(
            scale: _symbolM.pricePrecision,
            mode: isLong ? MSXRoundingMode.ceil : MSXRoundingMode.floor) ??
        '0';
  }

  /// 当前持仓价值所在档位的维持保证金率
  String mathMaintainMarginsRate() {
    final risk = _riskPosition;
    return risk.valid ? MSXFuturesMarkRisk.decimalText(risk.rate(risk.mark)) : "--";
  }

  /// 计算收益率： 浮动盈亏 / 仓位保证金
  // String mathProfitRate(String floatProfit, String positionMargins) {
  //   Decimal res = floatProfit.decimal | positionMargins.decimal;
  //   return res.toString();
  // }
  String mathProfitRate({bool isMathOwn = false}) {
    String floatProfit = mathFloatProfit(isMathOwn: isMathOwn);
    String positionMargins = position.isolatedMargin;
    Decimal res = floatProfit.decimal | positionMargins.decimal;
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
    final isolatedMargin = position.isolatedMargin;
    var floatProfit = mathFloatProfit_isolated(priceType: MSXJCCoinSelectedPrice.MARK);
    if (isMinPNL == true) {
      // ignore: non_constant_identifier_names
      final floatProfit_new = mathFloatProfit_isolated(priceType: MSXJCCoinSelectedPrice.NEW);
      if (floatProfit.decimal > floatProfit_new.decimal) {
        floatProfit = floatProfit_new;
      }
    }

    // max（保证金可手动增加的）= 可用；
    // max（保证金可手动减少的）=max（0，min（浮动保证金，浮动保证金+浮动盈亏））
    // 浮动保证金：当前保证金（包括起起始的和能够减少的）- 起始保证金；
    if (!_riskPosition.valid) return "0";
    final startMargins = _getMinPositionMargin();
    final floatMargins = isolatedMargin.decimal - startMargins;
    final res =
        MSXDecimalEx.max(0.decimal, MSXDecimalEx.min(floatMargins, floatMargins + floatProfit.decimal));
    return res.toString();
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
    final initial = position.startMargins(isUBased: _isUBased, par: _par.toString()).decimal;
    return MSXDecimalEx.max(MSXFuturesMarkRisk.decimalText(minimum).decimal, initial);
  }

  /// 计算保证金比率
  String mathMarginsRate() {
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
      final rate = maintainMargins.decimal | a;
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
      final rate = maintainMargins.decimal | dex;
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

  Decimal get _par => _symbolM.contractSize.decimal;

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
    final risks = _crossRiskPositions(skipUnconfigured: skipUnconfiguredPositions);
    if (risks == null || risks.any((p) => !p.valid)) return "--";
    return MSXFuturesMarkRisk.decimalText(
        risks.fold(Rational.zero, (sum, p) => sum + p.maintenance(p.mark)));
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
    final price = inputPrice ??
        MSXFuturesDataCenter.getMathPrice(
                coinType: coinType, symbol: _symbolM.symbol, priceType: priceType)
            .decimal;
    Decimal res = Decimal.zero;
    if (_isUBased && isLong) {
      // 多仓[DOWN]：浮动盈亏 = (标记价格 - 开仓均价) * 数量 * 面值
      res = zhang0 * _par * (price - _entryPrice);
    } else if (_isUBased && !isLong) {
      // 空仓[DOWN]：浮动盈亏 = (开仓均价 - 标记价格) * 数量 * 面值
      res = zhang0 * _par * (_entryPrice - price);
    } else if (!_isUBased && isLong) {
      // 多仓[DOWN]：浮动盈亏 = 数量 * 面值 * (1 / 开仓均价 - 1 / 标记价格)
      res = zhang0 * _par * ((Decimal.one | _entryPrice) - (Decimal.one | price));
    } else if (!_isUBased && !isLong) {
      // 空仓[DOWN]：浮动盈亏 = 数量 * 面值 * (1 / 标记价格 - 1 / 开仓均价)
      res = zhang0 * _par * ((Decimal.one | price) - (Decimal.one | _entryPrice));
    }
    return res.toString();
  }

  /// 计算浮动盈亏(全仓)
  /// isContainOwn 全仓计算中是否包含自身合约
  String mathFloatProfit_cross({bool? isContainOwn, MSXJCCoinSelectedPrice? priceType}) {
    Decimal res = Decimal.zero;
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
        if (isContainOwn == false && m.symbol == symbol) {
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
      final symbolM = MSXFuturesDataCenter.getSymbolModel(coinType: coinType, symbol: m.symbol);
      final price = MSXFuturesDataCenter.getMathPrice(
          coinType: coinType, symbol: symbolM.symbol, priceType: priceType);
      final par = symbolM.contractSize.toDouble();
      final isLong = m.isLong;
      if (isUBased && isLong) {
        // U本位多仓
        final a = m.positionSize.decimal * par.decimal * (price.decimal - m.entryPrice.decimal);
        res = res + a;
      } else if (isUBased && !isLong) {
        // U本位空仓
        final a = m.positionSize.decimal * par.decimal * (m.entryPrice.decimal - price.decimal);
        res = res + a;
      } else if (!isUBased && isLong) {
        // 币本位多仓
        final a = m.positionSize.decimal *
            par.decimal *
            ((Decimal.one | m.entryPrice.decimal) - (Decimal.one | price.decimal));
        res = res + a;
      } else if (!isUBased && !isLong) {
        // 币本位空仓
        final a = m.positionSize.decimal *
            par.decimal *
            ((Decimal.one | price.decimal) - (Decimal.one | m.entryPrice.decimal));
        res = res + a;
      }
    }

    return res.toString();
  }

  String mathMinPNL_cross({bool? isContainOwn, bool skipUnconfiguredPositions = false}) {
    // 可用余额仅汇总同一结算账户的全仓盈亏；缺价不能按价格零计算虚假亏损。
    // 最新价按 Web 只取统一 ticker c，缺失时该价格对应的盈亏取零，
    // 再与标记价盈亏取较小值；不能把缺失当成价格零或切换到成交/标记价。
    // 可用余额调用方在配置完整加载后可跳过列表外的下架仓位；其他风险计算仍保留未知保护。
    Decimal res = Decimal.zero;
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
        if (isContainOwn == false && m.symbol == symbol) {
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
      final symbolM = MSXFuturesDataCenter.getSymbolModel(coinType: coinType, symbol: m.symbol);
      // 配置缺失时无法判断它是否属于当前结算账户，跳过该旧仓位，继续计算其余已知仓位。
      if (symbolM.symbol.isEmpty || symbolM.coinUnit.isEmpty) {
        if (skipUnconfiguredPositions) continue;
        return '--';
      }
      if (symbolM.coinUnit != _symbolM.coinUnit) continue;
      final markPrice = MSXFuturesDataCenter.getMathPrice(
          coinType: coinType, symbol: symbolM.symbol, priceType: MSXJCCoinSelectedPrice.MARK);
      final newPrice = kGlobalRef.read(futuresStateProvider(type: coinType))
          .balanceTickerPriceFor(symbolM.symbol);
      if (symbolM.contractSize.decimal <= Decimal.zero ||
          (Decimal.tryParse(markPrice) ?? Decimal.zero) <= Decimal.zero ||
          m.entryPrice.decimal <= Decimal.zero) {
        return '--';
      }
      final hasLatestPrice = (Decimal.tryParse(newPrice) ?? Decimal.zero) > Decimal.zero;
      final par = symbolM.contractSize.toDouble();
      final isLong = m.isLong;

      if (isUBased && isLong) {
        // U本位多仓
        final markPNL =
            m.positionSize.decimal * par.decimal * (markPrice.decimal - m.entryPrice.decimal);
        final newPNL = hasLatestPrice
            ? m.positionSize.decimal * par.decimal * (newPrice.decimal - m.entryPrice.decimal)
            : Decimal.zero;
        final a = MSXDecimalEx.min(markPNL, newPNL);
        res = res + a;
      } else if (isUBased && !isLong) {
        // U本位空仓
        final markPNL =
            m.positionSize.decimal * par.decimal * (m.entryPrice.decimal - markPrice.decimal);
        final newPNL = hasLatestPrice
            ? m.positionSize.decimal * par.decimal * (m.entryPrice.decimal - newPrice.decimal)
            : Decimal.zero;
        final a = MSXDecimalEx.min(markPNL, newPNL);
        res = res + a;
      } else if (!isUBased && isLong) {
        // 币本位多仓
        final markPNL = m.positionSize.decimal *
            par.decimal *
            ((Decimal.one | m.entryPrice.decimal) - (Decimal.one | markPrice.decimal));
        final newPNL = hasLatestPrice ? m.positionSize.decimal *
            par.decimal *
            ((Decimal.one | m.entryPrice.decimal) - (Decimal.one | newPrice.decimal))
            : Decimal.zero;
        final a = MSXDecimalEx.min(markPNL, newPNL);
        res = res + a;
      } else if (!isUBased && !isLong) {
        // 币本位空仓
        final markPNL = m.positionSize.decimal *
            par.decimal *
            ((Decimal.one | markPrice.decimal) - (Decimal.one | m.entryPrice.decimal));
        final newPNL = hasLatestPrice ? m.positionSize.decimal *
            par.decimal *
            ((Decimal.one | newPrice.decimal) - (Decimal.one | m.entryPrice.decimal))
            : Decimal.zero;
        final a = MSXDecimalEx.min(markPNL, newPNL);
        res = res + a;
      }
    }

    return res.toString();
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
        balance: balance.walletBalance.decimal - balance.isolatedMargin.decimal -
            balance.openOrderMarginFrozen.decimal);
    return result?.format(_symbolM.pricePrecision) ?? "--";
  }
}
