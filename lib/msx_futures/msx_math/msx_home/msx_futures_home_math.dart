import 'package:dartx/dartx.dart';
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

  Decimal par = Decimal.zero; //合约面值
  Decimal takerFee = Decimal.zero; //taker费率
  Decimal balance = Decimal.zero; //可用余额

  MSXFuturesMath({
    required this.coinType,
    required this.symbolM,
    required this.price,
    required this.zhang,
    required this.inputCount,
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
    required Decimal par,
    required Decimal takerFee,
    required Decimal balance,
  }) {
    if (coinType.isUBased) {
      return MSXUsdtBasedMath(coinType: coinType, symbolM: symbolM, price: price, zhang: zhang, inputCount: inputCount, par: par, takerFee: takerFee, balance: balance,);
    } else {
      return MSXCoinBasedMath(coinType: coinType, symbolM: symbolM, price: price, zhang: zhang, inputCount: inputCount, par: par, takerFee: takerFee, balance: balance);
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

  /// 开多保证金
  Decimal openLongMargins();

  /// 开空保证金
  Decimal openShortMargins();

  /// 多仓风险档位最大可开
  Decimal longRiskMaxValue();

  /// 空仓风险档位最大可开
  Decimal shortRiskMaxValue();
}
