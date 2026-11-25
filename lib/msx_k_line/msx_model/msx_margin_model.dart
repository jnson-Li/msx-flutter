import 'package:decimal/decimal.dart';

class MSXMarginBalance {
  /// 发生时间
  int? time;

  /// 币种
  String? currency;

  /// 余额
  String? balance;

  /// 帐户 id
  int? accountId;

  /// 冻结
  String? forzen;

  /// 业务类型 SPOT：现货 LEVER：杠杆
  String? bizType;

  /// 市场（杠杆市场专用）
  String? symbol;

  /// 可用 = 余额 - 冻结
  double? available;

  /// 利息
  String? interest;

  /// 借款
  String? loan;

  /// 本金
  String? capital;

  MSXMarginBalance(
      {this.time,
      this.currency,
      this.balance,
      this.accountId,
      this.forzen,
      this.bizType,
      this.symbol,
      this.available,
      this.interest,
        this.loan,
        this.capital});

  MSXMarginBalance.fromJson(Map<String, dynamic> json) {
    time = json['t'];
    currency = json['c'];
    balance = json['b'];
    accountId = json['a'];
    forzen = json['f'];
    bizType = json['z'];
    symbol = json['s'];
    interest = json['i'];
    loan = json['l'];
    capital = json['p'];
    Decimal b = Decimal.tryParse(
      balance ?? '0',
    ) ?? Decimal.zero;
    Decimal f = Decimal.tryParse(forzen ?? '0') ?? Decimal.zero;
    available = (b - f).toDouble();
  }
}
