import 'package:decimal/decimal.dart';

enum MSXFeeDeductionIssue {
  balanceUnavailable,
  insufficient,
  invalidAsset,
  conflict,
  unavailable,
  unknown,
}

/// 账户由登录态提供；scope 用于本地页面隔离，symbolId 仅随概览查询提交。
class MSXFeeDeductionTarget {
  const MSXFeeDeductionTarget({
    required this.productLine,
    required this.symbolId,
    required this.symbol,
    required this.scope,
    this.underlyingType,
    this.displayName,
  });

  final String productLine;
  final String symbolId;
  final String symbol;
  final String scope;
  final String? underlyingType;

  /// 当前市场配置的展示名，不参与请求或账户隔离标识。
  final String? displayName;
  bool get isFutures => productLine.endsWith('FUTURES');
  String get key => '$scope:$productLine:$symbolId';
  // 合约产品线由路径区分，只有 RWA 合约包含 rwa 段。
  String get prefix {
    if (productLine == 'CRYPTO_FUTURES') {
      return '/ex/future-u/user/fee-deduction';
    }
    if (productLine == 'RWA_FUTURES') {
      return '/ex/future-u/user/rwa/fee-deduction';
    }
    return '/ex/spot/account/fee-deduction';
  }

  bool get isValid =>
      const {
        'CRYPTO_SPOT',
        'RWA_SPOT',
        'CRYPTO_FUTURES',
        'RWA_FUTURES',
      }.contains(productLine) &&
      RegExp(r'^[1-9][0-9]{0,18}$').hasMatch(symbolId);

  bool accepts(MSXFeeDeductionOverview overview) =>
      overview.productLine == productLine &&
      (underlyingType == null || overview.underlyingType == underlyingType);
}

String? _decimalText(Object? value) {
  if (value == null) return null;
  final text = value.toString();
  return Decimal.tryParse(text) == null ? null : text;
}

/// 百分比保留十进制精度；0 和负 Maker 费率都是有效值，缺失才显示未知。
String msxFeePercent(String? value) {
  final decimal = Decimal.tryParse(value ?? '');
  return decimal == null ? '--' : '${decimal * Decimal.fromInt(100)}%';
}

class MSXFeeDirectionRates {
  MSXFeeDirectionRates.fromJson(Map<dynamic, dynamic> json)
      : makerRate = _decimalText(json['makerRate']),
        takerRate = _decimalText(json['takerRate']),
        discountedMakerRate = _decimalText(json['discountedMakerRate']),
        discountedTakerRate = _decimalText(json['discountedTakerRate']);

  final String? makerRate;
  final String? takerRate;
  final String? discountedMakerRate;
  final String? discountedTakerRate;
  String maker(bool discounted) =>
      msxFeePercent(discounted ? discountedMakerRate : makerRate);
  String taker(bool discounted) =>
      msxFeePercent(discounted ? discountedTakerRate : takerRate);
}

/// 原费率和折后费率均由服务端决策，客户端不重复叠加 VIP 或按当前配置补算。
class MSXFeeDeductionOverview {
  MSXFeeDeductionOverview._({
    required this.productLine,
    required this.symbolId,
    required this.symbol,
    required this.lineEnabled,
    required this.discountRatio,
    required this.enabled,
    required this.version,
    required this.buy,
    required this.sell,
    required this.futuresRates,
    this.available,
    this.assetUsage,
    this.underlyingType,
    this.currency = 'MSX',
  });

  factory MSXFeeDeductionOverview.fromJson(Map<dynamic, dynamic> json) {
    final preference = json['preference'];
    final productLine = json['productLine'];
    final version = preference is Map ? preference['version'] : null;
    final ratio = _decimalText(json['discountRatio']);
    final decimal = Decimal.tryParse(ratio ?? '');
    if (productLine is! String ||
        json['lineEnabled'] is! bool ||
        preference is! Map ||
        preference['enabled'] is! bool ||
        version is! String ||
        !RegExp(r'^[0-9]+$').hasMatch(version) ||
        decimal == null ||
        decimal < Decimal.zero ||
        decimal > Decimal.one) {
      throw const FormatException('Invalid fee deduction overview');
    }
    final msx = json['msx'];
    final buy = json['buy'];
    final sell = json['sell'];
    return MSXFeeDeductionOverview._(
      productLine: productLine, symbolId: json['symbolId']?.toString() ?? '',
      symbol: json['symbol']?.toString() ?? '',
      lineEnabled: json['lineEnabled'], discountRatio: ratio!,
      enabled: preference['enabled'], version: version,
      // 顶层费率不替代缺失方向；避免将方向覆盖或用户优惠丢失后显示错误费率。
      buy: MSXFeeDirectionRates.fromJson(buy is Map ? buy : const {}),
      sell: MSXFeeDirectionRates.fromJson(sell is Map ? sell : const {}),
      futuresRates: MSXFeeDirectionRates.fromJson(json),
      available: msx is Map ? _decimalText(msx['available']) : null,
      currency: msx is Map
          ? (msx['currency'] ?? msx['coin'] ?? 'MSX').toString().toUpperCase()
          : 'MSX',
      assetUsage: msx is Map ? msx['assetUsage']?.toString() : null,
      underlyingType: json['underlyingType']?.toString(),
    );
  }

  final String productLine;
  final String symbolId;
  final String symbol;
  final bool lineEnabled;
  final String discountRatio;
  final bool enabled;
  final String version;
  final MSXFeeDirectionRates buy;
  final MSXFeeDirectionRates sell;

  /// 合约弹窗只读顶层费率，缺失时保持未知，不套用 buy/sell 方向对象。
  final MSXFeeDirectionRates futuresRates;
  final String? available;
  /// 只在展示边界去除无效尾零，原始余额继续保留接口精度；缺失或非法值显示未知。
  String get availableDisplay =>
      Decimal.tryParse(available ?? '')?.toString() ?? '--';
  final String currency;
  final String? assetUsage;
  final String? underlyingType;
  String get discountPercent =>
      (Decimal.parse(discountRatio) * Decimal.fromInt(100)).toString();

  MSXFeeDeductionOverview saved(MSXFeePreferenceResult result) =>
      MSXFeeDeductionOverview._(
        productLine: productLine,
        symbolId: symbolId,
        symbol: symbol,
        lineEnabled: lineEnabled,
        discountRatio: discountRatio,
        enabled: result.enabled,
        version: result.version,
        buy: buy,
        sell: sell,
        futuresRates: futuresRates,
        available: available,
        currency: currency,
        assetUsage: assetUsage,
        underlyingType: underlyingType,
      );
}

class MSXFeePreferenceResult {
  MSXFeePreferenceResult.fromJson(Map<dynamic, dynamic> json)
      : productLine = json['productLine']?.toString() ?? '',
        symbolId = json['symbolId']?.toString() ?? '',
        enabled = json['enabled'] == true,
        version = json['version']?.toString() ?? '' {
    if (json['status'] != 'ACCEPTED' ||
        json['enabled'] is! bool ||
        json['version'] is! String ||
        !RegExp(r'^[0-9]+$').hasMatch(version)) {
      throw const FormatException('Invalid fee deduction acceptance');
    }
  }
  final String productLine;
  final String symbolId;
  final bool enabled;
  final String version;
}
