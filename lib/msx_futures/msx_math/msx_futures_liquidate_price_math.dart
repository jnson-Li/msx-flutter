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
    _inputZhang = _state.getZhang(longShortType).decimal;
  }
  MSXKlineMarketType coinType; // 市场类型
  MSXLongShortDirection longShortType; // 多空类型
  MSXFuturesPositionModel position; // 对应下单方向的仓位
  MSXFuturesSymbolModel symbolM; //交易对模型
  Decimal costMargin; // 下单开仓保证金

  late MSXFuturesState _state; // 下单数据
  // late bool _isHavePosition; // 是否有对应下单方向的仓位

  bool get _isUBased => symbolM.isUBased;
  Decimal get _par => symbolM.contractSize.decimal;

  // 下单数量、价格、保证金
  late Decimal _inputZhang;
  Decimal get _inputPrice {
    Decimal price = _state.priceInputValue.decimal;
    if (_state.orderType == MSXFuturesOrderType.MARKET) {
      price = _state.tickerM.c.decimal;
    }
    return price;
  }
  // MSXFuturesPositionModel get _inputPostion {
  //   final p = MSXFuturesPositionModel.fromMap({});
  //   p.positionSize = _inputZhang.toString();
  //   p.entryPrice = _inputPrice.toString();
  //   p.positionType = longShortType.value;
  //   return p;
  // }

  // 持仓数量、价格
  Decimal get _zhang => position.positionSize.decimal;
  Decimal get _entryPrice => position.entryPrice.decimal;

  List<MSXFuturesLeverageModel> get _leverList {
    return MSXFuturesDataCenter.getLeverList(
        coinType: coinType, symbol: symbolM.symbol);
  }

  /// 计算强平价格
  String mathLiquidatePrice() {
    if (_state.getLeverType(longShortType) == MSXLeverageType.ISOLATED) {
      return _mathLiquidatePrice_isolated();
    } else {
      return _mathLiquidatePrice_cross();
    }
  }

  /// 当前持仓价值所在档位的维持保证金率
  String _mathMaintainMarginsRate() {
    Decimal value = 0.decimal;
    final zhang = _zhang + _inputZhang;
    if (_isUBased) {
      value = zhang * _par * _openAvgPrice;
    } else {
      value = zhang * _par | _openAvgPrice;
    }

    var list =
        _leverList.where((e) => value <= e.maxNominalValue.decimal).toList();
    list.sort((a, b) => Decimal.parse(a.maxNominalValue)
        .compareTo(Decimal.parse(b.maxNominalValue)));
    final res = list.isEmpty ? "0" : list.first.maintMarginRate;
    return res;
  }

  /// 计算维持保证金(逐仓)
  String _mathMaintainMargins_isolated({
    required Decimal zhang,
    required Decimal price,
  }) {
    final maintMarginsRate = _mathMaintainMarginsRate().decimal;
    Decimal res = Decimal.zero;
    if (_isUBased) {
      res = zhang * _par * price * maintMarginsRate;
    } else {
      res = (zhang * _par | price) * maintMarginsRate;
    }
    return res.toString();
  }

// 开仓均价计算公式:
// U本位合约(同市场同方向)
// 开仓均价=[(仓位张数*成交均价)+(下单张数*下单价格) ]/(仓位张数+下单张数)

// 币本位合约(同市场同方向)
// 开仓均价=(仓位张数+下单张数) / [(仓位张数/成交均价)+(下单张数/下单价格)]
  Decimal get _openAvgPrice {
    Decimal res = Decimal.zero;
    if (_isUBased) {
      final a = (_zhang * _entryPrice) + (_inputZhang * _inputPrice);
      final b = _zhang + _inputZhang;
      res = a | b;
    } else {
      final a = _zhang + _inputZhang;
      final b = (_zhang | _entryPrice) + (_inputZhang | _inputPrice);
      res = a | b;
    }
    return res;
  }

  /// 计算单个逐仓强平价格
  String _mathLiquidatePrice_isolated() {
    // *开仓均价:计算当前准备下单和当前市场同方向仓位的开仓仓均价
    // *数量:下单数量+当前市场同方向仓位数量
    // *维持保证金:维持保证金之和(下单数量+当前市场同方向仓位数量对应的仓位名义价值)
    // *仓位保证金:开仓保证金+当前市场同方向仓位保证金

    final balanceM = MSXFuturesDataCenter.getUserBalance(
        coinType: coinType, coin: symbolM.coinUnit);
    if (balanceM == null) {
      return "--";
    }
    final availableBalance = balanceM.walletBalance.decimal -
        balanceM.isolatedMargin.decimal -
        balanceM.openOrderMarginFrozen.decimal;
    if (availableBalance <= 0.decimal) {
      return "--";
    }

    final zhang = _inputZhang + _zhang;
    final par = _par;
    final entryPrice = _openAvgPrice;
    final isolatedMargin = costMargin + position.isolatedMargin.decimal;

    // 维持保证金
    final maintainMargins = _mathMaintainMargins_isolated(
            zhang: _inputZhang + _zhang, price: entryPrice)
        .decimal;

    final isUBased = coinType.isUBased;
    final isLong = longShortType.isLong;
    Decimal res = Decimal.zero;

    if (isUBased && isLong) {
      // U本位多仓
      // 多仓[UP]：强平价格 = (开仓均价 * 数量 * 面值 + 维持保证金 - 仓位保证金) / (数量 * 面值)（向上取整）
      res = (maintainMargins - isolatedMargin + entryPrice * zhang * par) |
          (zhang * par);
    } else if (isUBased && !isLong) {
      // U本位空仓
      // 空仓[DOWN]：强平价格 = (开仓均价 * 数量 * 面值 - 维持保证金 + 仓位保证金)  / (数量 * 面值)（向下取整）
      res = (entryPrice * zhang * par - maintainMargins + isolatedMargin) |
          (zhang * par);
    } else if (!isUBased && isLong) {
      // 币本位多仓
      // 多仓[UP]：强平价格 = 开仓均价 * 数量 * 面值  / (数量 * 面值 + 开仓均价 * (仓位保证金 - 维持保证金))（向上取整）
      final a = (zhang * par + entryPrice * (isolatedMargin - maintainMargins));
      res = (entryPrice * zhang * par) | a;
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
    return res.formatString(digits: symbolM.pricePrecision, mode: mode);
  }

  /// 计算全仓强平价格
  String _mathLiquidatePrice_cross() {
    // *多仓数量、空仓数量:计算当前准备下单和当前市场的全仓仓位数量
    // *多仓均价、空仓均价:计算当前准备下单和当前市场的全个仓仓位均价
    // *全仓维持保证金之和:计算当前准备下单和全仓维持保证金之和

    final isUBased = symbolM.isUBased;
    final symbol = symbolM.symbol;
    final par = symbolM.contractSize;
    // 结算币种数据
    Decimal lp_sizeSum = Decimal.zero;
    Decimal lp_priceSum = Decimal.zero;
    Decimal lp_count = Decimal.zero;

    Decimal sp_sizeSum = Decimal.zero;
    Decimal sp_priceSum = Decimal.zero;
    Decimal sp_count = Decimal.zero;

    for (var p in _state.allPositionList) {
      if (p.isIsolated || p.symbol != symbol) {
        continue;
      }
      if (p.positionSize.decimal <= 0.decimal) {
        continue;
      }
      if (p.isLong) {
        lp_sizeSum += p.positionSize.decimal;
        lp_priceSum += p.entryPrice.decimal;
        lp_count += Decimal.one;
      } else {
        sp_sizeSum += p.positionSize.decimal;
        sp_priceSum += p.entryPrice.decimal;
        sp_count += Decimal.one;
      }
    }

    // 加上下单的数量
    if (longShortType.isLong) {
      lp_sizeSum += _inputZhang;
      lp_priceSum = _openAvgPrice;
      lp_count += Decimal.one;
    } else {
      sp_sizeSum += _inputZhang;
      sp_priceSum = _openAvgPrice;
      sp_count += Decimal.one;
    }

    // 多仓数量-空仓数量=0，则永不爆仓，爆仓价显示--
    if (lp_sizeSum == sp_sizeSum) {
      return "--";
    }
    // ∑全仓维持保证金
    final maintainMargin = _mathMaintainMargins_cross();
    // ∑除本仓位其他全仓仓位未实现盈亏(对应币种(币本位) 全币种(u本位))
    final profit = MSXFuturesPositionMath(coinType: coinType, position: position)
        .mathFloatProfit_cross(isContainOwn: false);
    //dex（共享保证金） = 钱包余额 - ∑逐仓仓位保证金 - ∑委托保证金(对应币种) + ∑除本仓位其他全仓仓位未实现盈亏(对应币种(币本位) 全币种(u本位))
    // !获取余额传入参数为coin，不是symbol
    // !availableBalance = walletBalance - isolatedMargin - openOrderMarginFrozen
    final balanceM = MSXFuturesDataCenter.getUserBalance(
        coinType: coinType, coin: symbolM.coinUnit);
    if (balanceM == null) {
      return "--";
    }
    final availableBalance = balanceM.walletBalance.decimal -
        balanceM.isolatedMargin.decimal -
        balanceM.openOrderMarginFrozen.decimal;
    //  final availableBalance = balanceM.availableBalance.decimal;
    final dex = availableBalance + profit.decimal;
    if (availableBalance <= 0.decimal) {
      return "--";
    }

    // 最后, 计算强平价格
    Decimal forcePrice = Decimal.zero;
    // *多空仓数量为面值*张数
    if (isUBased) {
      // final long = lp_sizeSum * lp_priceSum | lp_count;
      // final short = sp_sizeSum * sp_priceSum | sp_count;
      final long = lp_sizeSum * lp_priceSum;
      final short = sp_sizeSum * sp_priceSum;
      final a = par.decimal * (long - short);
      final b = dex - maintainMargin.decimal;
      final c = par.decimal * (lp_sizeSum - sp_sizeSum);
      forcePrice = (a - b) | c;
    } else {
      final a = par.decimal * (lp_sizeSum - sp_sizeSum);
      final long = lp_sizeSum | lp_priceSum | lp_count;
      final short = sp_sizeSum | sp_priceSum | sp_count;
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
    final mode = (lp_sizeSum - sp_sizeSum) > 0.decimal
        ? MSXRoundingMode.ceil
        : MSXRoundingMode.floor;
    return forcePrice.formatString(digits: symbolM.pricePrecision, mode: mode);
  }

  /// 计算维持保证金(全仓)
  String _mathMaintainMargins_cross() {
    Decimal res = Decimal.zero;
    for (MSXFuturesPositionModel m in _state.allPositionList) {
      if (m.isIsolated) {
        continue;
      }
      if (!_isUBased && m.symbol != this.symbolM.symbol) {
        continue;
      }
      final symbolM = MSXFuturesDataCenter.getSymbolModel(
          coinType: coinType, symbol: m.symbol);
      final par = symbolM.contractSize.decimal;
      final maintMarginRate =
          MSXFuturesPositionMath(coinType: coinType, position: m)
              .mathMaintainMarginsRate();
      if (symbolM.isUBased) {
        final a = m.positionSize.decimal *
            par *
            m.entryPrice.decimal *
            maintMarginRate.decimal;
        res = res + a;
      } else {
        final a = (m.positionSize.decimal * par | m.entryPrice.decimal) *
            maintMarginRate.decimal;
        res = res + a;
      }
    }
    // 加上下单数量的维持保证金
    final maintainMargins_order =
        _mathMaintainMargins_isolated(zhang: _inputZhang, price: _inputPrice)
            .decimal;
    res += maintainMargins_order;
    return res.toString();
  }
}
