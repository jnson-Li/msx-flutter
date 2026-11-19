import 'package:dartx/dartx.dart';
import 'package:rational/rational.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/main.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_lever_model_provider.dart';
import 'package:msx/msx_futures/msx_math/msx_home/msx_futures_math_ubased.dart';
import 'package:msx/msx_futures/msx_math/msx_home/msx_futures_math_cbased.dart';

abstract class MSXFuturesMath {
  MSXKlineMarketType coinType = MSXKlineMarketType.uType; //合约类型
  MSXFuturesSymbolModel symbolM; //交易对
  String get symbol => symbolM.symbol;
  Decimal price = Decimal.zero; //计算价格
  Decimal zhang = Decimal.zero; //计算数量(张)
  Decimal inputCount = Decimal.zero; //数量(输入框)
  final Decimal? costValueLeverage;

  Decimal par = Decimal.zero; //合约面值
  Decimal takerFee = Decimal.zero; //taker费率
  final Rational balance; // 可用余额

  MSXFuturesMath({
    required this.coinType,
    required this.symbolM,
    required this.price,
    required this.zhang,
    required this.inputCount,
    this.costValueLeverage,
    required this.par,
    required this.takerFee,
    required this.balance,
  });

  factory MSXFuturesMath.init({
    required MSXKlineMarketType coinType,
    required MSXFuturesSymbolModel symbolM,
    required Decimal price,
    required Decimal zhang,
    required Decimal inputCount,
    Decimal? costValueLeverage,
    required Decimal par,
    required Decimal takerFee,
    required Rational balance,
  }) {
    if (coinType.isUBased) {
      return MSXUsdtBasedMath(coinType: coinType, symbolM: symbolM, price: price, zhang: zhang, inputCount: inputCount, costValueLeverage: costValueLeverage, par: par, takerFee: takerFee, balance: balance);
    } else {
      return MSXCoinBasedMath(coinType: coinType, symbolM: symbolM, price: price, zhang: zhang, inputCount: inputCount, costValueLeverage: costValueLeverage, par: par, takerFee: takerFee, balance: balance);
    }
  }

  // 单位类型
  MSXUnitType get unitType {
    return kGlobalRef.read(futuresStateProvider(type: coinType)).unitType;
  }

  // 仓位数组
  List<MSXFuturesPositionModel> get _allPositionList {
    return MSXFuturesDataCenter.getPositionList(coinType: coinType, symbol: symbolM.symbol);
  }
  MSXFuturesPositionModel get longPosition => _getPosition(MSXLongShortDirection.LONG);
  MSXFuturesPositionModel get shortPosition => _getPosition(MSXLongShortDirection.SHORT);
  Decimal get longLever => longPosition.leverage.decimal > 0.decimal ? longPosition.leverage.decimal : symbolM.initLeverage.decimal;
  Decimal get shortLever {
    var p = shortPosition;
    // 简约模式取多仓杠杆倍数
    if (kGlobalRef.read(leverModelProvider(coinType)).isSimpleMode) {
      p = longPosition;
    }
    return p.leverage.decimal > 0.decimal ? p.leverage.decimal : symbolM.initLeverage.decimal;
  }

  /// 获取指定方向的仓位
  MSXFuturesPositionModel _getPosition(MSXLongShortDirection sideType) {
    String sideValue = sideType == MSXLongShortDirection.LONG ? "LONG" : "SHORT";
    final p = _allPositionList.firstOrNullWhere((e) => e.positionSide == sideValue && e.symbol == symbol && e.welfareAccount == false);
    return p ?? MSXFuturesPositionModel.fromMap({});
  }

  // 杠杆分层数组
  List<MSXFuturesLeverageModel> get _leverList {
    return MSXFuturesDataCenter.getLeverList(coinType: coinType, symbol: symbolM.symbol);
  }
  Decimal? get longLeverMaxNominal => _getLeverMaxNominalValue(MSXLongShortDirection.LONG);
  Decimal? get shortLeverMaxNominal => _getLeverMaxNominalValue(MSXLongShortDirection.SHORT);

  /// 当前杠杆所处的最大档位中的最大名义价值
  Decimal? _getLeverMaxNominalValue(MSXLongShortDirection sideType) {
    var lever = sideType == MSXLongShortDirection.LONG ? longLever : shortLever;
    var list = _leverList.where((e) => lever <= e.maxLeverage.decimal).toList();
    if (list.isEmpty) {
      return null;
    }
    list.sort((a, b) => a.maxNominalValue.decimal.compareTo(b.maxNominalValue.decimal));
    final res = list.last.maxNominalValue.decimal;
    return res;
  }

  // 多仓计算价格

  // 空仓计算价格

  /// 可开多数量
  Decimal openLongAmounts();

  /// 可开空数量
  Decimal openShortAmounts();

  /// Max 展示允许支持小数数量的市场保留精度；旧市场仍按整数张展示。
  Decimal openLongDisplayAmounts() => openLongAmounts().floor();
  Decimal openShortDisplayAmounts() => openShortAmounts().floor();

  /// 扣除平仓挂单占用后计算可平张数；异常负数按零处理，不能放大持仓额度。
  static Decimal closableQuantity(MSXFuturesPositionModel position) {
    final size = MSXDecimalEx.max(position.positionSize.decimal, Decimal.zero);
    final frozen = MSXDecimalEx.max(position.closeOrderSize.decimal, Decimal.zero);
    return MSXDecimalEx.max(size - frozen, Decimal.zero);
  }

  /// 可平多数量
  Decimal closeLongAmounts();

  /// 可平空数量
  Decimal closeShortAmounts();

  /// 余额、费率和档位先在有理数中完成计算，整张或小数张在数量边界再向下取整。
  Rational openingQuantity({required bool isLong}) {
    final balanceCap = balanceOpeningLimit(isLong: isLong);
    final riskCap = riskOpeningLimit(isLong: isLong);
    final cap = riskCap != null && riskCap < balanceCap ? riskCap : balanceCap;
    return cap > Rational.zero ? cap : Rational.zero;
  }

  Rational balanceOpeningLimit({required bool isLong}) {
    final leverage = isLong ? longLever : shortLever;
    final cost = _notionalPerContract * openingRate(leverage);
    return cost > Rational.zero ? balance / cost : Rational.zero;
  }

  Rational get _notionalPerContract {
    if (price <= Decimal.zero || par <= Decimal.zero) return Rational.zero;
    return coinType.isUBased ? (price * par).toRational() : par / price;
  }

  Rational openingRate(Decimal leverage) => leverage > Decimal.zero
      ? (Decimal.one / leverage) + takerFee.toRational()
      : Rational.zero;

  Rational? riskOpeningLimit({required bool isLong}) {
    final maxNominal = isLong ? longLeverMaxNominal : shortLeverMaxNominal;
    if (maxNominal == null) return null;
    final cost = _notionalPerContract;
    if (cost <= Rational.zero) return Rational.zero;
    final position = isLong ? longPosition : shortPosition;
    final entry = position.entryPrice.decimal;
    final size = position.positionSize.decimal * par;
    final positionValue = coinType.isUBased
        ? (size * entry).toRational()
        : entry > Decimal.zero ? size / entry : Rational.zero;
    final rate = openingRate(isLong ? longLever : shortLever);
    final frozen = position.openOrderMarginFrozen.decimal.toRational();
    final orderValue = rate > Rational.zero ? frozen / rate : Rational.zero;
    return (maxNominal.toRational() - positionValue - orderValue) / cost;
  }

  Decimal? longRiskMaxValue() =>
      riskOpeningLimit(isLong: true)?.toDecimal(scaleOnInfinitePrecision: 32);

  Decimal? shortRiskMaxValue() =>
      riskOpeningLimit(isLong: false)?.toDecimal(scaleOnInfinitePrecision: 32);

  Rational? _openingMargin({required bool isLong}) {
    final isCost = unitType == MSXUnitType.costValue;
    if (isCost && costValueLeverage == null) return inputCount.toRational();
    final leverage =
        isCost ? costValueLeverage! : isLong ? longLever : shortLever;
    final notional = _notionalPerContract;
    if (leverage <= Decimal.zero || notional <= Rational.zero) return null;
    return notional * zhang.toRational() / leverage.toRational();
  }

  /// 校验直接比较有理数，保证金显示的舍入结果不回流到业务校验。
  bool hasOpeningMargin({required bool isLong}) {
    final margin = _openingMargin(isLong: isLong);
    return margin != null && margin <= balance;
  }

  Decimal openLongMargins() => _displayMargin(isLong: true);
  Decimal openShortMargins() => _displayMargin(isLong: false);

  Decimal _displayMargin({required bool isLong}) =>
      _openingMargin(isLong: isLong)?.toDecimal(
        scaleOnInfinitePrecision: 32,
        toBigInt: (value) => value.ceil(),
      ) ?? Decimal.zero;
}
