import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// 面向用户的数量一律按合约面值换算，并带上币种/计价单位。
class MSXFuturesQuantityText {
  // 共享数量输入框按多空两侧校验，只要任一侧不满足规则就提示用户。
  static bool hasInvalidInput({
    required String input,
    required bool sliderActive,
    required Iterable<Decimal> quantities,
    required Decimal minQty,
    MSXUnitType? unitType,
  }) =>
      input.trim().isNotEmpty &&
      !sliderActive &&
      ((unitType == MSXUnitType.cont && input.contains('.')) ||
          quantities.any(
            (quantity) =>
                !MSXFuturesOrderQuantity.isValid(quantity, minQty: minQty),
          ));

  static String unit(MSXFuturesSymbolModel symbol) =>
      (symbol.isUBased ? symbol.baseCoin : symbol.quoteCoin).toUpperCase();

  static String minimumAmount(MSXFuturesSymbolModel symbol) =>
      (symbol.contractSize.decimal *
              MSXFuturesOrderQuantity.minimum(symbol.minQty.decimal))
          .toString();

  static String minimum(BuildContext context, MSXFuturesSymbolModel symbol) =>
      context.l10n().futures_quantity_contract_hint.format([
        minimumAmount(symbol),
        unit(symbol),
      ]);

  /// 单位设置中说明一张的币值和该合约实际允许的最低下单量。
  static String contractUnitDescription(
      BuildContext context, MSXFuturesSymbolModel symbol) {
    final contractSize = symbol.contractSize.decimal;
    final minContracts = MSXFuturesOrderQuantity.minimum(symbol.minQty.decimal);
    return context.l10n().futures_contract_unit_description.format([
      contractSize.toString(),
      unit(symbol),
      minContracts.toString(),
      (contractSize * minContracts).toString(),
      unit(symbol),
    ]);
  }

  static String error(
      BuildContext context, MSXFuturesSymbolModel symbol, Decimal quantity) {
    return constraint(
      context,
      input: quantity * symbol.contractSize.decimal,
      minimum: Decimal.parse(minimumAmount(symbol)),
      step: symbol.contractSize.decimal,
      unit: unit(symbol),
    );
  }

  /// 张数输入区优先指出整数规则；整数张低于门槛时同时展示张数和折合币量。
  static String inputError(
    BuildContext context,
    MSXFuturesSymbolModel symbol, {
    required String input,
    required Decimal quantity,
    required MSXUnitType unitType,
    Decimal? minimumCostValue,
    Decimal? minimumNominalValue,
  }) {
    if (unitType == MSXUnitType.cont) {
      if (input.contains('.')) {
        return context.l10n().futures_quantity_integer_contract_error;
      }
    }
    if (quantity < MSXFuturesOrderQuantity.minimum(symbol.minQty.decimal)) {
      return minimumContractHint(
        context,
        symbol,
        minimumCostValue: unitType == MSXUnitType.costValue
            ? minimumCostValue
            : null,
        minimumNominalValue: unitType == MSXUnitType.nominalValue
            ? minimumNominalValue
            : null,
      );
    }
    return error(context, symbol, quantity);
  }

  static String minimumContractHint(
    BuildContext context,
    MSXFuturesSymbolModel symbol, {
    Decimal? minimumCostValue,
    Decimal? minimumNominalValue,
  }) {
    final minContracts =
        MSXFuturesOrderQuantity.minimum(symbol.minQty.decimal).toString();
    if (minimumCostValue != null) {
      final costPrecision = symbol.coinPrecision;
      final costUnit =
          (symbol.isUBased ? symbol.quoteCoin : symbol.baseCoin).toUpperCase();
      final costText = minimumCostValue.scaleString(
        digits: costPrecision,
        mode: MSXRoundingMode.ceil,
      );
      return context.l10n().futures_quantity_contract_min_cost_hint.format([
        minContracts,
        minimumAmount(symbol),
        unit(symbol),
        costText,
        costUnit,
      ]);
    }
    if (minimumNominalValue != null) {
      final nominalText = minimumNominalValue.scaleString(
        digits: symbol.coinPrecision,
        mode: MSXRoundingMode.ceil,
      );
      final nominalUnit =
          (symbol.isUBased ? symbol.quoteCoin : symbol.baseCoin).toUpperCase();
      return context.l10n().futures_quantity_contract_min_nominal_hint.format([
        minContracts,
        minimumAmount(symbol),
        unit(symbol),
        nominalText,
        nominalUnit,
      ]);
    }
    return context.l10n().futures_quantity_contract_min_hint.format([
      minContracts,
      minimumAmount(symbol),
      unit(symbol),
    ]);
  }

  // 复用张数展示换算的反向公式，保证最低成本提示与成本价值输入规则一致。
  static Decimal minimumCostValue({
    required MSXFuturesSymbolModel symbol,
    required Decimal price,
    required BigInt leverage,
  }) {
    final minimumContracts =
        MSXFuturesOrderQuantity.minimum(symbol.minQty.decimal);
    return MSXUnitConverter.getShowDecimalAmounts(
      unitType: MSXUnitType.costValue,
      isUBased: symbol.isUBased,
      zhang: minimumContracts,
      par: symbol.contractSize.toString(),
      price: price.toString(),
      lever: leverage.toInt(),
    ).decimal;
  }

  // 名义价值按最低张数和当前价格换算，不受杠杆影响。
  static Decimal minimumNominalValue({
    required MSXFuturesSymbolModel symbol,
    required Decimal price,
  }) {
    final minimumContracts =
        MSXFuturesOrderQuantity.minimum(symbol.minQty.decimal);
    return MSXUnitConverter.getShowDecimalAmounts(
      unitType: MSXUnitType.nominalValue,
      isUBased: symbol.isUBased,
      zhang: minimumContracts,
      par: symbol.contractSize.toString(),
      price: price.toString(),
    ).decimal;
  }

  /// 最小下单与步长是不同约束，提示明确显示当前市场配置，不承诺自动修改输入。
  static String constraint(
    BuildContext context, {
    required Decimal input,
    required Decimal minimum,
    required Decimal step,
    required String unit,
  }) {
    if (input < minimum) {
      return context.l10n().futures_quantity_contract_hint.format([
        minimum.toString(),
        unit,
      ]);
    }
    return context.l10n().futures_quantity_rule_error.format([
      step.toString(),
      unit,
    ]);
  }
}
