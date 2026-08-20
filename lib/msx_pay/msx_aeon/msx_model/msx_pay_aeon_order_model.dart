/// JpAeonOrderModel
/// 该模型用于表示 AEON 订单的完整信息，包括
/// 法币、数币、订单状态、时间、汇率及收款人等字段。
class MSXPayAeonOrderModel {
  /// 订单ID
  final String? orderNo;

  /// 交易类型
  final String? txType;

  /// 法币订单金额
  final String? fiatAmount;

  /// 法币代码 (如: VND, PHP, BRL, NGN, MXN 等)
  final String? fiat;

  /// 数币订单金额
  final String? cryptoAmount;

  /// 数币代币 (如: usdt 等)
  final String? crypto;

  /// 交易成本（包含手续费）
  final String? totalCost;

  /// 汇率
  final String? exchangeRate;

  /// 收款人名称
  final String? payeeName;

  /// 状态
  final String? state;

  /// 完成时间（格式: yyyy-MM-dd HH:mm:ss）
  final int? completeTime;

  /// 订单过期时间
  final int? expireTime;

  /// 创建时间
  final int? createTime;

  /// 支付密码错误时剩余尝试次数
  final int? remainingAttempts;

  const MSXPayAeonOrderModel({
    this.orderNo,
    this.txType,
    this.fiatAmount,
    this.fiat,
    this.cryptoAmount,
    this.crypto,
    this.totalCost,
    this.exchangeRate,
    this.payeeName,
    this.state,
    this.completeTime,
    this.expireTime,
    this.createTime,
    this.remainingAttempts,
  });

  /// 从 JSON 构造模型
  factory MSXPayAeonOrderModel.fromJson(Map<String, dynamic> json) {
    return MSXPayAeonOrderModel(
      orderNo: json['orderNo'] as String?,
      txType: json['txType'] as String?,
      fiatAmount: json['fiatAmount'] as String?,
      fiat: json['fiat'] as String?,
      cryptoAmount: json['cryptoAmount'] as String?,
      crypto: json['crypto'] as String?,
      totalCost: json['totalCost'] as String?,
      exchangeRate: json['exchangeRate'] as String?,
      payeeName: json['payeeName'] as String?,
      state: json['state'] as String?,
      completeTime: json['completeTime'] as int?,
      expireTime: json['expireTime'] as int?,
      createTime: json['createTime'] as int?,
      remainingAttempts: json['remainingAttempts'] as int?,
    );
  }

  /// 转换为 JSON
  Map<String, dynamic> toJson() => {
        if (orderNo != null) 'orderNo': orderNo,
        if (txType != null) 'txType': txType,
        if (fiatAmount != null) 'fiatAmount': fiatAmount,
        if (fiat != null) 'fiat': fiat,
        if (cryptoAmount != null) 'cryptoAmount': cryptoAmount,
        if (crypto != null) 'crypto': crypto,
        if (totalCost != null) 'totalCost': totalCost,
        if (exchangeRate != null) 'exchangeRate': exchangeRate,
        if (payeeName != null) 'payeeName': payeeName,
        if (state != null) 'state': state,
        if (completeTime != null) 'completeTime': completeTime,
        if (expireTime != null) 'expireTime': expireTime,
        if (createTime != null) 'createTime': createTime,
        if (remainingAttempts != null) 'remainingAttempts': remainingAttempts,
      };
}
