import 'package:flutter/cupertino.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_decimal_ext.dart';
import 'package:msx/msx_futures/msx_enums.dart';

class MSXUnitHelper {
  /// 把张数转换为当前需要展示的单位数量
  /// @param constNum 张数
  /// @param price 当前价格
  /// @param futuresSize 面值
  /// @param unitType 需要转换的单位类型
  /// @param futuresType 合约类型
  /// @param quoteCoinDisplayPrecision 计价币种精度
  /// @param baseCoinDisplayPrecision 标的币种精度
  static double contToUnit(MSXUnitType unitType,
      {required int contNum,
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
        precision = 0;
        break;
      case MSXUnitType.amount:
        precision = config.parPrecision;
        break;
      case MSXUnitType.costValue:
        break;
      case MSXUnitType.nominalValue:
        if (!isCoinFutures) {
          precision = config.parPrecision;
        }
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