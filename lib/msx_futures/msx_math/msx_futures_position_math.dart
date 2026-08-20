import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/main.dart';
import 'package:rational/rational.dart';

import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';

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
        : MSXFuturesMarketConfigRepository()
                .getFuturesMarketConfig(symbol: position.symbol, isUFutures: coinType.isFutureU)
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
    final value = position.positionValue(isUBased: _isUBased, par: _par.toString()).decimal;
    var list = _leverList.where((e) => value <= e.maxNominalValue.decimal).toList();
    list.sort(
        (a, b) => Decimal.parse(a.maxNominalValue).compareTo(Decimal.parse(b.maxNominalValue)));
    final res = list.isEmpty ? "0" : list.first.maintMarginRate;
    return res;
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
  String mathFloatProfit({bool isMathOwn = false, bool isContainOwn = false}) {
    if (position.isIsolated || isMathOwn) {
      return mathFloatProfit_isolated();
    } else {
      return mathFloatProfit_cross(isContainOwn: isContainOwn);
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
    final startMargins = _getMinPositionMargin();
    final floatMargins = isolatedMargin.decimal - startMargins;
    final res =
        MSXDecimalEx.max(0.decimal, MSXDecimalEx.min(floatMargins, floatMargins + floatProfit.decimal));
    return res.toString();
  }

  /// 计算最低仓位保证金
  Decimal _getMinPositionMargin() {
    Decimal res = 0.decimal;
    final isLong = position.isLong;
    final maintMargin = mathMaintainMargins().decimal;
    final liqFee = _symbolM.liquidationFee.decimal;
    final startMargins = position.startMargins(isUBased: _isUBased, par: _par.toString()).decimal;

    if (_symbolM.isUBased) {
      /// U本位
      // 多仓：最低仓位保证金（起始保证金） = max（维持保证金 + 开仓价格*数量*面值 - （开仓价格*（1-2%）*数量*面值）/（1+强平手续费），起始保证金）
      // 空仓：最低仓位保证金（起始保证金） = max（维持保证金 - 开仓价格*数量*面值 + （开仓价格*（1+2%）*数量*面值）/（1-强平手续费），起始保证金）
      if (isLong) {
        final a = maintMargin + _entryPrice * _zhang * _par;
        final b = _entryPrice * 0.98.decimal * _zhang * _par;
        final c = b | (1.decimal + liqFee);
        final d = a - c;
        res = MSXDecimalEx.max(d, startMargins);
      } else {
        final a = maintMargin - _entryPrice * _zhang * _par;
        final b = _entryPrice * 1.02.decimal * _zhang * _par;
        final c = b | (1.decimal - liqFee);
        final d = a + c;
        res = MSXDecimalEx.max(d, startMargins);
      }
    } else {
      /// 币本位
      // 多仓：最低仓位保证金（起始保证金） = max(维持保证金 + (数量*面值)/开仓价格 - (数量*面值)/((1+强平手续费)*开仓价格*(1-2%))，起始保证金)
      // 空仓：最低仓位保证金（起始保证金） = max(维持保证金 - (数量*面值)/开仓价格 + (数量*面值)/((1-强平手续费)*开仓价格*(1+2%)，起始保证金)
      if (isLong) {
        final a = (1.decimal + liqFee) * _entryPrice * 0.98.decimal;
        final b = _zhang * _par | _entryPrice;
        final c = maintMargin + b - a;
        res = MSXDecimalEx.max(c, startMargins);
      } else {
        final a = (1.decimal - liqFee) * _entryPrice * 1.02.decimal;
        final b = _zhang * _par | _entryPrice;
        final c = maintMargin - b + a;
        res = MSXDecimalEx.max(c, startMargins);
      }
    }
    return res;
  }

  /// 计算保证金比率
  String mathMarginsRate() {
    final profit = mathFloatProfit(isContainOwn: true);
    final maintainMargins = mathMaintainMargins();

    if (position.isIsolated) {
      /*
         逐仓：每个仓位的保证金率独立计算
         1.保证金余额=逐仓保证金+逐仓未实现盈亏
         2.维持保证金=仓位名义价值*维持保证金率（风险档位）
         3.保证金比率=维持保证金/保证金余额
         */
      final a = position.isolatedMargin.decimal + profit.decimal;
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
      final rate = maintainMargins.decimal | dex;
      return rate.toString();
    }
  }
}

/// Private
extension MSXFuturesPositionMathEx on MSXFuturesPositionMath {
  /// Private
  List<MSXFuturesLeverageModel> get _leverList {
    return MSXFuturesDataCenter.getLeverList(coinType: coinType, symbol: position.symbol);
  }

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
    final maintMarginsRate = mathMaintainMarginsRate().decimal;
    Decimal res = Decimal.zero;
    if (_isUBased) {
      res = _zhang * _par * _entryPrice * maintMarginsRate;
    } else {
      res = (_zhang * _par | _entryPrice) * maintMarginsRate;
    }
    return res.toString();
  }

  /// 计算维持保证金(全仓)
  String mathMaintainMargins_cross() {
    Decimal res = Decimal.zero;
    for (MSXFuturesPositionModel m in _allPositionList) {
      if (m.isIsolated) {
        continue;
      }
      if (!_isUBased && m.symbol != _symbolM.symbol) {
        continue;
      }
      final symbolM = MSXFuturesDataCenter.getSymbolModel(coinType: coinType, symbol: m.symbol);
      final par = symbolM.contractSize.decimal;
      final maintMarginRate =
          MSXFuturesPositionMath(coinType: coinType, position: m).mathMaintainMarginsRate();
      if (symbolM.isUBased) {
        final a = m.positionSize.decimal * par * m.entryPrice.decimal * maintMarginRate.decimal;
        res = res + a;
      } else {
        final a = (m.positionSize.decimal * par | m.entryPrice.decimal) * maintMarginRate.decimal;
        res = res + a;
      }
    }
    return res.toString();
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

  String mathMinPNL_cross({bool? isContainOwn}) {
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
      final markPrice = MSXFuturesDataCenter.getMathPrice(
          coinType: coinType, symbol: symbolM.symbol, priceType: MSXJCCoinSelectedPrice.MARK);
      final newPrice = MSXFuturesDataCenter.getMathPrice(
          coinType: coinType, symbol: symbolM.symbol, priceType: MSXJCCoinSelectedPrice.NEW);
      final par = symbolM.contractSize.toDouble();
      final isLong = m.isLong;

      if (isUBased && isLong) {
        // U本位多仓
        final markPNL =
            m.positionSize.decimal * par.decimal * (markPrice.decimal - m.entryPrice.decimal);
        final newPNL =
            m.positionSize.decimal * par.decimal * (newPrice.decimal - m.entryPrice.decimal);
        final a = MSXDecimalEx.min(markPNL, newPNL);
        res = res + a;
      } else if (isUBased && !isLong) {
        // U本位空仓
        final markPNL =
            m.positionSize.decimal * par.decimal * (m.entryPrice.decimal - markPrice.decimal);
        final newPNL =
            m.positionSize.decimal * par.decimal * (m.entryPrice.decimal - newPrice.decimal);
        final a = MSXDecimalEx.min(markPNL, newPNL);
        res = res + a;
      } else if (!isUBased && isLong) {
        // 币本位多仓
        final markPNL = m.positionSize.decimal *
            par.decimal *
            ((Decimal.one | m.entryPrice.decimal) - (Decimal.one | markPrice.decimal));
        final newPNL = m.positionSize.decimal *
            par.decimal *
            ((Decimal.one | m.entryPrice.decimal) - (Decimal.one | newPrice.decimal));
        final a = MSXDecimalEx.min(markPNL, newPNL);
        res = res + a;
      } else if (!isUBased && !isLong) {
        // 币本位空仓
        final markPNL = m.positionSize.decimal *
            par.decimal *
            ((Decimal.one | markPrice.decimal) - (Decimal.one | m.entryPrice.decimal));
        final newPNL = m.positionSize.decimal *
            par.decimal *
            ((Decimal.one | newPrice.decimal) - (Decimal.one | m.entryPrice.decimal));
        final a = MSXDecimalEx.min(markPNL, newPNL);
        res = res + a;
      }
    }

    return res.toString();
  }

  /// 计算单个逐仓强平价格
  String _mathForcePrice_isolated(Decimal? margins) {
    final isUBased = _isUBased;
    final zhang = _zhang;
    final par = _par;
    final entryPrice = _entryPrice;
    final isLong = position.isLong;
    final isolatedMargin = margins ?? position.isolatedMargin.decimal;

    Decimal res = Decimal.zero;
    // 维持保证金
    Decimal maintainMargins = _mathMaintainMargins_isolated().decimal;

    if (isUBased && isLong) {
      // U本位多仓
      // 多仓[UP]：强平价格 = (开仓均价 * 数量 * 面值 + 维持保证金 - 仓位保证金) / (数量 * 面值)（向上取整）
      res = (maintainMargins - isolatedMargin + entryPrice * zhang * par) | (zhang * par);
    } else if (isUBased && !isLong) {
      // U本位空仓
      // 空仓[DOWN]：强平价格 = (开仓均价 * 数量 * 面值 - 维持保证金 + 仓位保证金)  / (数量 * 面值)（向下取整）
      res = (entryPrice * zhang * par - maintainMargins + isolatedMargin) | (zhang * par);
    } else if (!isUBased && isLong) {
      // 币本位多仓
      // 多仓[UP]：强平价格 = 开仓均价 * 数量 * 面值  / (数量 * 面值 + 开仓均价 * (仓位保证金 - 维持保证金))（向上取整）
      res = entryPrice * zhang * par |
          (zhang * par + entryPrice * (isolatedMargin - maintainMargins));
    } else if (!isUBased && !isLong) {
      // 币本位空仓
      // 空仓[DOWN]：强平价格 = 开仓均价 * 数量 * 面值  / (数量 * 面值 + 开仓均价 * (维持保证金 - 仓位保证金))（向下取整）
      res = entryPrice * zhang * par |
          (zhang * par + entryPrice * (maintainMargins - isolatedMargin));
    }
    if (res < Decimal.zero) {
      return "--";
    }
    final mode = position.isLong ? MSXRoundingMode.ceil : MSXRoundingMode.floor;
    return res.formatString(digits: _symbolM.pricePrecision, mode: mode);
  }

  /// 计算全仓强平价格
  String _mathForcePrice_cross() {
    final isUBased = _symbolM.isUBased;
    // final baseCoin = _symbolM.baseCoin;
    // final contractType = _symbolM.contractType;
    final symbol = _symbolM.symbol;
    final par = _symbolM.contractSize;
    // 结算币种数据
    Decimal lpSizesum = Decimal.zero;
    Decimal lpPricesum = Decimal.zero;
    Decimal lpCount = Decimal.zero;

    Decimal spSizesum = Decimal.zero;
    Decimal spPricesum = Decimal.zero;
    Decimal spCount = Decimal.zero;

    for (var p in _allPositionList) {
      if (p.isIsolated || p.symbol != symbol) {
        continue;
      }
      if (p.isLong) {
        lpSizesum += p.positionSize.decimal;
        lpPricesum += p.entryPrice.decimal;
        lpCount += Decimal.one;
      } else {
        spSizesum += p.positionSize.decimal;
        spPricesum += p.entryPrice.decimal;
        spCount += Decimal.one;
      }
    }

    // 多仓数量-空仓数量=0，则永不爆仓，爆仓价显示--
    if (lpSizesum == spSizesum) {
      return "--";
    }
    // ∑全仓维持保证金
    final maintainMargin = mathMaintainMargins_cross();
    // ∑除本仓位其他全仓仓位未实现盈亏(对应币种(币本位) 全币种(u本位))
    final profit = mathFloatProfit_cross(isContainOwn: false);
    //dex（共享保证金） = 钱包余额 - ∑逐仓仓位保证金 - ∑委托保证金(对应币种) + ∑除本仓位其他全仓仓位未实现盈亏(对应币种(币本位) 全币种(u本位))
    // !获取余额传入参数为coin，不是symbol
    // final balanceModel = MSXFuturesDataCenter.getBalanceModel(symbol);
    // final dex = balanceModel.walletBalance.decimal -
    //     balanceModel.isolatedMargin.decimal -
    //     balanceModel.openOrderMarginFrozen.decimal +
    //     profit.decimal;
    // !availableBalance = walletBalance - isolatedMargin - openOrderMarginFrozen

    // final balanceM = MSXFuturesDataCenter.getUserBalance(
    //     coinType: coinType, coin: _symbolM.coinUnit);
    final balanceM = _balanceM;

    if (balanceM == null) {
      return "--";
    }
    final availableBalance = balanceM.walletBalance.decimal -
        balanceM.isolatedMargin.decimal -
        balanceM.openOrderMarginFrozen.decimal;
    final dex = availableBalance + profit.decimal;

    // 最后, 计算强平价格
    Decimal forcePrice = Decimal.zero;
    // *多空仓数量为面值*张数
    if (isUBased) {
      final long = lpSizesum * lpPricesum | lpCount;
      final short = spSizesum * spPricesum | spCount;
      final a = par.decimal * (long - short);
      final b = dex - maintainMargin.decimal;
      final c = par.decimal * (lpSizesum - spSizesum);
      forcePrice = (a - b) | c;
    } else {
      final a = par.decimal * (lpSizesum - spSizesum);
      final long = lpSizesum | lpPricesum | lpCount;
      final short = spSizesum | spPricesum | spCount;
      final b = par.decimal * (long - short);
      final c = dex - maintainMargin.decimal;
      forcePrice = a | (b + c);
    }
    // 强平价格小于0显示--
    if (forcePrice < Decimal.zero) {
      return "--";
    }

    //多仓数量-空仓数量>0，则小于强平价爆仓（强平价向上取整）
    //多仓数量-空仓数量<0，则大于强平价爆仓（强平价向下取整）
    final mode = (lpSizesum - spSizesum) > 0.decimal ? MSXRoundingMode.ceil : MSXRoundingMode.floor;
    return forcePrice.formatString(digits: _symbolM.pricePrecision, mode: mode);
  }
}
