import 'package:msx/msx_futures/msx_math/msx_futures_exact_decimal.dart';
import 'package:msx/msx_futures/msx_math/msx_contract_quantity_display.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXUnitConverter {
  /// 数量显示精度需要覆盖交易对允许的最小数量，面值为 1 也不代表只能显示整数。
  static int maxDisplayPrecision({
    required MSXUnitType unitType,
    required MSXFuturesSymbolModel symbol,
    required int unitPrecision,
  }) {
    int minimumPrecision;
    switch (unitType) {
      case MSXUnitType.cont:
        minimumPrecision = symbol.minQty.decimal.scale;
        break;
      case MSXUnitType.amount:
        minimumPrecision =
            (symbol.contractSizeString.decimal * symbol.minQty.decimal).scale;
        break;
      case MSXUnitType.nominalValue:
      case MSXUnitType.costValue:
        minimumPrecision = 0;
        break;
    }
    return minimumPrecision > unitPrecision ? minimumPrecision : unitPrecision;
  }

  /// 将输入单位换算为合约数量，保留支持小数下单的市场精度。
  static Decimal getDecimalZhang({
    required MSXUnitType unitType,
    required MSXLongShortDirection sideType,
    required bool isUBased,
    required String par,
    required String amounts,
    required String inputPrice,
    required String newestPrice,
    required BigInt leverage,
  }) {
    Decimal price = inputPrice.decimal;
    if (isUBased) {
      if (sideType == MSXLongShortDirection.LONG) {
        price = MSXDecimalEx.max(price, 0.decimal);
      } else {
        price = MSXDecimalEx.max(price, newestPrice.decimal);
      }
    } else {
      if (sideType == MSXLongShortDirection.LONG) {
        price = MSXDecimalEx.min(price, newestPrice.decimal);
      } else {
        price = MSXDecimalEx.max(price, 0.decimal);
      }
    }

    // 单位回填再提交不经过 double；除法仅在最后提交边界按协议处理张数。
    Decimal divide(Decimal left, Decimal right) => right == Decimal.zero
        ? Decimal.zero : (left / right).toDecimal(scaleOnInfinitePrecision: 32);
    Decimal cont = 0.decimal;
    if (isUBased) {
      switch (unitType) {
        case MSXUnitType.cont:
          cont = amounts.decimal;
          break;
        case MSXUnitType.amount:
          cont = divide(amounts.decimal, par.decimal);
          break;
        case MSXUnitType.nominalValue:
          cont = divide(divide(amounts.decimal, price), par.decimal);
          break;
        case MSXUnitType.costValue:
          cont = (divide(divide(amounts.decimal, price), par.decimal)) * leverage.decimal;
          break;
      }
    } else {
      switch (unitType) {
        case MSXUnitType.cont:
          cont = amounts.decimal;
          break;
        case MSXUnitType.amount:
          cont = divide(amounts.decimal, par.decimal);
          break;
        case MSXUnitType.nominalValue:
          cont = divide(amounts.decimal * price, par.decimal);
          break;
        case MSXUnitType.costValue:
          cont = (divide(amounts.decimal * price, par.decimal)) * leverage.decimal;
          break;
      }
    }

    if (amounts.decimal == 0.decimal) {
      return Decimal.zero;
    }
    return cont;
  }

  /// 旧整数张入口保持原行为；支持小数的交易链路应使用 [getDecimalZhang]。
  static BigInt getZhang({
    required MSXUnitType unitType,
    required MSXLongShortDirection sideType,
    required bool isUBased,
    required String par,
    required String amounts,
    required String inputPrice,
    required String newestPrice,
    required BigInt leverage,
  }) {
    final cont = getDecimalZhang(
      unitType: unitType,
      sideType: sideType,
      isUBased: isUBased,
      par: par,
      amounts: amounts,
      inputPrice: inputPrice,
      newestPrice: newestPrice,
      leverage: leverage,
    );
    if (cont == Decimal.zero) return BigInt.zero;
    return cont.toBigInt();
  }

  /// 系统计算的委托数量统一按整数张向下取整，且不自动补到最小张数。
  static Decimal normalizeOrderZhang({
    required Decimal value,
    required Decimal minimum,
  }) =>
      MSXFuturesOrderQuantity.floor(value, minQty: minimum);

  /// 数量占比只在滑杆绘制时转浮点；业务数量和百分比文案全程使用 Decimal。
  static Decimal amountPercent({required Decimal amount, required Decimal maximum}) {
    if (amount <= Decimal.zero || maximum <= Decimal.zero) return Decimal.zero;
    if (amount >= maximum) return Decimal.fromInt(100);
    return (amount * Decimal.fromInt(100)).divideExact(maximum);
  }

  /// 根据最大可下数量和滑杆百分比计算实际合约数量。
  static Decimal getSliderZhang({
    required Decimal maximum,
    required int percent,
    required Decimal minimum,
  }) {
    if (maximum <= Decimal.zero || percent <= 0 || minimum <= Decimal.zero) {
      return Decimal.zero;
    }
    if (maximum < minimum) return Decimal.zero;
    final value = (maximum * Decimal.fromInt(percent)).divideExact(Decimal.fromInt(100));
    return normalizeOrderZhang(value: value, minimum: minimum);
  }

  /// 张转为对应单位的数量
  ///   - unitType: 单位类型
  ///   - isUBased: 是否为U本位
  ///   - cont: 张
  ///   - par: 面值
  ///   - price: 价格
  ///   - leverage: (可选) 杠杆倍数，默认值1(成本价值=名义价值)
  ///   - isPredict: (可选) 是否为预测合约
  static String getShowAmounts({
    required MSXUnitType unitType,
    required bool isUBased,
    required BigInt zhang,
    required String par,
    required String price,
    int lever = 1,
    bool isPredict = false,
  }) => getShowDecimalAmounts(
    unitType: unitType, isUBased: isUBased, zhang: zhang.decimal,
    par: par, price: price, lever: lever, isPredict: isPredict,
  );

  /// 小数数量的展示换算不经过 BigInt，避免面值为 1 的市场将不足一币截为 0。
  static String getShowDecimalAmounts({
    required MSXUnitType unitType,
    required bool isUBased,
    required Decimal zhang,
    required String par,
    required String price,
    int lever = 1,
    bool isPredict = false,
  }) {
    // 展示入口统一验证张数/面值/价格/杠杆，缺失输入不显示为真实零数量。
    final value = MSXContractQuantityDisplay.convert(
      contracts: zhang.toString(), contractSize: par, unit: unitType,
      isUBased: isUBased, price: price, leverage: lever,
    );
    if (value == null) return '--';
    // 该公共入口同时用于输入回填，保留既有除法精度以兼容反算张数。
    // 盘口/成交展示与输入回填均使用精确转换，输入边界额外处理循环小数反算。
    if (!isUBased && (unitType == MSXUnitType.nominalValue || unitType == MSXUnitType.costValue)) {
      // 币本位输入回填的循环小数在 32 位边界向上取整，避免原整数张反算后少一张。
      // 这是显式输入边界舍入，全程保留 Rational，不借助 double 或 epsilon 修正。
      final nominal = zhang * par.decimal / price.decimal;
      final refill = unitType == MSXUnitType.costValue ? nominal / lever.decimal.toRational() : nominal;
      return refill.toDecimal(scaleOnInfinitePrecision: 32, toBigInt: (v) => v.ceil()).toString();
    }
    return value.toString();
  }
}
