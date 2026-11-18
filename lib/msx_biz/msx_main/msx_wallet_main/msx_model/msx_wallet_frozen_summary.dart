import 'package:decimal/decimal.dart';

/// 把接口返回的金额/比例统一保存为十进制字符串。
///
/// 字符串原样保留（校验可解析）；整数直接转字符串；若上游 JSON 已被解析成 `double`，
/// 通过 [Decimal] 还原成普通小数，避免 `1e-7` 这类科学计数法文案流入展示层。
String? _decimalText(Object? value) {
  if (value == null) return null;
  if (value is String) {
    final text = value.trim();
    return Decimal.tryParse(text) == null ? null : text;
  }
  if (value is int) return value.toString();
  if (value is double) {
    if (!value.isFinite) return null;
    return Decimal.tryParse(value.toString())?.toString();
  }
  return null;
}

/// 兼容后端把整型字段（类型、时间戳、周期）以字符串返回的情况，避免类型转换异常。
num? _numValue(Object? value) {
  if (value is num) return value;
  if (value is String) return num.tryParse(value.trim());
  return null;
}

class MSXWalletFrozenSummary {
  String? currency;
  String? frozenAmount;
  num? type; //1：手续费 2：时间周期
  String? feeType; //手续费类型 现货：SPOT 合约：FUTURES 现货/合约：SPOT,FUTURES
  num? timeCycle; //时间周期 -- 时间周期天数
  String? timeCycleUnlockAmount; //时间周期 -- 周期解锁数量
  String? feeDiscountRate; //手续费 -- 手续费抵扣比例，0.58 表示 58%
  num? createdTime;
  num? expirationTime;

  MSXWalletFrozenSummary(
      {this.currency,
      this.frozenAmount,
      this.type,
      this.feeType,
      this.timeCycle,
      this.timeCycleUnlockAmount,
      this.feeDiscountRate,
      this.createdTime,
      this.expirationTime});

  MSXWalletFrozenSummary.fromJson(Map<String, dynamic> json) {
    currency = json['currency'];
    frozenAmount = _decimalText(json['frozenAmount']);
    type = _numValue(json['type']);
    feeType = json['feeType'];
    timeCycle = _numValue(json['timeCycle']);
    timeCycleUnlockAmount = _decimalText(json['timeCycleUnlockAmount']);
    feeDiscountRate = _decimalText(json['feeDiscountRate']);
    createdTime = _numValue(json['createdTime']);
    expirationTime = _numValue(json['expirationTime']);
  }

  /// 手续费抵扣比例的整数百分比文案，例如 `0.58` -> `58%`。
  ///
  /// 比例用 [Decimal] 乘 100 后向零截断到整数，不经过 `double`，
  /// 缺失或非法时按 0 处理。
  String get feeDiscountPercentText {
    final rate = Decimal.tryParse(feeDiscountRate ?? '') ?? Decimal.zero;
    final percent = (rate * Decimal.fromInt(100)).truncate();
    return '${percent.toBigInt()}%';
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['currency'] = currency;
    data['frozenAmount'] = frozenAmount;
    data['type'] = type;
    data['feeType'] = feeType;
    data['timeCycle'] = timeCycle;
    data['timeCycleUnlockAmount'] = timeCycleUnlockAmount;
    data['feeDiscountRate'] = feeDiscountRate;
    data['createdTime'] = createdTime;
    data['expirationTime'] = expirationTime;
    return data;
  }
}

class MSXWalletUnlockRecords {
  num? createdTime;
  String? amount;

  MSXWalletUnlockRecords({this.createdTime, this.amount});

  MSXWalletUnlockRecords.fromJson(Map<String, dynamic> json) {
    createdTime = _numValue(json['createdTime']);
    amount = _decimalText(json['amount']);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['createdTime'] = createdTime;
    data['amount'] = amount;
    return data;
  }
}
