import 'package:flutter/cupertino.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_decimal_ext.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';

class MSXUnitHelper {
  /// 订单簿单档名义价值：按该档价格与合约类型换算，不使用行情最新价。
  static double depthNominalValue({
    required num contractCount,
    required double price,
    required double contractSize,
    required MSXFuturesType futuresType,
  }) {
    if (price <= 0 || contractSize <= 0) return 0;
    final contracts = d(contractCount.toString());
    final face = d(contractSize.toString());
    final levelPrice = d(price.toString());
    final isUBased = futuresType == MSXFuturesType.uFuturesPerpetual ||
        futuresType == MSXFuturesType.demoUFuturesPerpetual ||
        futuresType == MSXFuturesType.uFuturesDelivery;
    final value = isUBased
        ? contracts * face * levelPrice
        : contracts * face | levelPrice;
    return double.tryParse(value.toString()) ?? 0;
  }

  /// 订单簿单档估算开仓成本：名义价值除以当前杠杆。
  static double depthCostValue({
    required num contractCount,
    required double price,
    required double contractSize,
    required int leverage,
    required MSXFuturesType futuresType,
  }) {
    if (leverage <= 0) return 0;
    final nominalValue = depthNominalValue(
      contractCount: contractCount,
      price: price,
      contractSize: contractSize,
      futuresType: futuresType,
    );
    return double.tryParse((d(nominalValue.toString()) |
                d(leverage.toString()))
            .toString()) ??
        0;
  }

  /// 把合约张数转换为按指定杠杆估算的开仓成本。
  /// 成本以名义价值除以杠杆计算；杠杆由调用方提供，避免隐式依赖全局方向状态。
  static double contToCostValue({
    required num contNum,
    required double price,
    required double futuresSize,
    required int leverage,
    required MSXFuturesType futuresType,
  }) {
    if (leverage <= 0) return 0;
    final nominalValue = contToUnit(
      MSXUnitType.nominalValue,
      contNum: contNum,
      price: price,
      futuresSize: futuresSize,
      futuresType: futuresType,
    );
    return double.tryParse(
          (d(nominalValue.toString()) | d(leverage.toString())).toString(),
        ) ??
        0;
  }

  /// 把张数转换为当前需要展示的单位数量
  /// @param constNum 张数
  /// @param price 当前价格
  /// @param futuresSize 面值
  /// @param unitType 需要转换的单位类型
  /// @param futuresType 合约类型
  /// @param quoteCoinDisplayPrecision 计价币种精度
  /// @param baseCoinDisplayPrecision 标的币种精度
  static double contToUnit(MSXUnitType unitType,
      {required num contNum,
      required double price,
      required double futuresSize,
      required MSXFuturesType futuresType} // 标的币种精度
      ) {
    if (unitType == MSXUnitType.cont) {
      return contNum.toDouble();
    }
    switch (futuresType) {
      case MSXFuturesType.uFuturesPerpetual:
      case MSXFuturesType.demoUFuturesPerpetual:
      case MSXFuturesType.uFuturesDelivery:
        switch (unitType) {
          case MSXUnitType.cont:
            return contNum.toDouble();
          case MSXUnitType.amount:

            /// 数量 = 张数 x 面值
            final resultDecimal =
                d(contNum.toString()) * d(futuresSize.toString());
            return double.tryParse(resultDecimal.toString()) ?? 0.0;
          case MSXUnitType.costValue: // 成本价值暂时未计算和名义价值一致
          case MSXUnitType.nominalValue:

            ///名义价值 = 张数 x 面值 x 价格
            final resultDecimal = d(contNum.toString()) *
                d(futuresSize.toString()) *
                d(price.toString());
            return double.tryParse(resultDecimal.toString()) ?? 0.0;
        }

      case MSXFuturesType.coinFuturesPerpetual:
      case MSXFuturesType.demoCoinFuturesPerpetual:
      case MSXFuturesType.coinFuturesDelivery:
        switch (unitType) {
          case MSXUnitType.cont:
            return contNum.toDouble();
          case MSXUnitType.amount:

            ///数量 = 张数 x 面值
            final resultDecimal =
                d(contNum.toString()) * d(futuresSize.toString());
            return double.tryParse(resultDecimal.toString()) ?? 0.0;

          case MSXUnitType.costValue:
          case MSXUnitType.nominalValue:

            /// 成本价值暂未计算 币本位和数量一致
            /// 名义价值 = 张数 x 面值 ÷ 价格
            final resultDecimal = d(contNum.toString()) *
                d(futuresSize.toString()) /
                d(price.toString());
            return resultDecimal.toDouble();
        }
      case MSXFuturesType.uFuturesPrediction:
        return double.parse(
            (d(contNum.toString()) * d(futuresSize.toString())).toString());
    }
  }

  /// 根据合约市场[futuresType]的配置[config]获取当前需要展示的单位[unitType]的精度
  static int contUnitPrecision(MSXUnitType unitType,
      {required MSXFuturesType futuresType, required MSXFuturesSymbolModel config}) {
    final isCoinFutures = futuresType == MSXFuturesType.coinFuturesPerpetual ||
        futuresType == MSXFuturesType.coinFuturesDelivery ||
        futuresType == MSXFuturesType.demoCoinFuturesPerpetual;
    var precision = isCoinFutures
        ? config.baseCoinDisplayPrecision
        : config.quoteCoinDisplayPrecision;
    switch (unitType) {
      case MSXUnitType.cont:
        // 合约张数允许小数时，精度由接口的最小交易单位决定。
        precision = d(config.minQty.toString()).scale;
        break;
      case MSXUnitType.amount:
        precision = config.parPrecision;
        break;
      case MSXUnitType.costValue:
        break;
      case MSXUnitType.nominalValue:
        // U 本位名义价值以计价币展示，精度应跟随计价币配置，而不是合约面值精度。
        break;
    }
    if (config.contractType == 'PREDICT') {
      return config.quoteCoinDisplayPrecision;
    }
    return precision;
  }

  /// 展示数量单位
  static String? amountsUnit(BuildContext context,
      {required MSXUnitType unitType,
      required MSXKlineMarketType type,
      required MSXFuturesSymbolModel config}) {
    final baseText = config.baseCoin.toUpperCase();
    final quoteText = config.quoteCoin.toUpperCase();
    final isUBased = type.isUBased;
    switch (unitType) {
      case MSXUnitType.cont:
        return context.l10n().futures_cont;
      case MSXUnitType.amount:
        return isUBased ? baseText : quoteText;
      case MSXUnitType.costValue:
        return isUBased ? quoteText : baseText;
      case MSXUnitType.nominalValue:
        return isUBased ? quoteText : baseText;
    }
  }
}
