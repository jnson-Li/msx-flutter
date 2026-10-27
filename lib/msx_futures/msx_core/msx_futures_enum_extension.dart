
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

// 合约相关枚举扩展
extension MSXUnitTypeEx on MSXUnitType {
  String getName(BuildContext context) {
    switch (this) {
      case MSXUnitType.cont: return context.l10n().count;
      case MSXUnitType.amount: return context.l10n().count;
      case MSXUnitType.costValue: return context.l10n().futures_unit_cost_value;
      case MSXUnitType.nominalValue: return context.l10n().futures_nominal_value;
    }
  }
}

extension MSXPositionDirectionEx on MSXPositionDirection {
  bool get isOpen {
    return this == MSXPositionDirection.OPEN;
  }
  bool get isClose {
    return this == MSXPositionDirection.CLOSE;
  }
}

extension MSXLongShortDirectionEx on MSXLongShortDirection {

  bool get isLong {
    return this == MSXLongShortDirection.LONG;
  }

  String get value {
    return this == MSXLongShortDirection.LONG ? "LONG" : "SHORT";
  }
}

extension MSXFuturesTypeEx on MSXKlineMarketType {

  /// 是否为U本位
  bool get isUBased {
    switch (this) {
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.deUType:
      case MSXKlineMarketType.forceType:
      case MSXKlineMarketType.simUType:
      case MSXKlineMarketType.rwaFutures:
        return true;
      default:
        return false;
    }
  }

  /// 是否是币本位
  bool get isCBased {
    switch (this) {
      case MSXKlineMarketType.cType:
      case MSXKlineMarketType.deCType:
      case MSXKlineMarketType.simCType:
        return true;
      default:
        return false;
    }
  }

  /// 展示数量单位
  String amountsUnit({MSXUnitType? unitType, MSXFuturesSymbolModel? symbolModel, required WidgetRef ref}) {
    final symbolM = symbolModel ?? ref.read(futuresStateProvider(type: this)).symbolM;
    final amountsType = ref.read(futuresStateProvider(type: this)).unitType;
    final baseText = symbolM.baseCoin.toUpperCase();
    final quoteText = symbolM.quoteCoin.toUpperCase();

    final isUBased = this.isUBased;
    final type = unitType ?? amountsType;
    switch (type) {
      case MSXUnitType.cont:
        return (ref as BuildContext).l10n().futures_cont;
      case MSXUnitType.amount:
        return isUBased ? baseText : quoteText;
      case MSXUnitType.costValue:
        return isUBased ? quoteText : baseText;
      case MSXUnitType.nominalValue:
        return isUBased ? quoteText : baseText;
    }
  }
}
