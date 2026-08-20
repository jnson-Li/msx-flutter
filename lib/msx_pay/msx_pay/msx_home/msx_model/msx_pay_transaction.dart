class MSXPayTransactionModel {
  /// 新接口加入,后续查看都需要用id 查询资金流水记录
  int? id;

  final String? txId;
  final String? oderId;

  /// 1-扫码付款 2-扫码收款 3-转账 4-充值 5-理财申购 6-理财赎回 7-入金 8-出金 9-扫码支付 10 扫码手续费 11 退款
  @Deprecated("if you have new function then use new type subTxType (MSXPaySubTxType)")
  final int? txType;
  final String? txTypeDescription;

  /// 1 processing  2 success 3 fail
  int? status;
  final String? statusDescription;

  final String? currency;
  final double? amount;
  final String? amountStr;

  final int? payerId;
  final String? payerName;

  final int? payeeId;
  final String? payeeName;

  final int? createTime; // 毫秒时间戳

  final int? completeTime;

  final int? recipientType;

  //display according to recipient type;
  final String? recipient;

  // 入金渠道
  final String? channelCode;

  // 是否是商户
  final int? merchantStatus;

  // 商户订单号 只有资金流水详情才有
  final String? merchantOrderNo;

  final String? remark;

  /// 新增字段显示 101-扫码付款 202-扫码收款 301-转账付款 302-转账收款 401-充值付款 402-充值收款
  /// 501-理财申购付款 501-理财申购收款 601-理财赎回付款 602-理财赎回收款 701-入金付款 702-入金收款
  /// 801-出金付款 802-出金收款 901-扫码支付付款 902-扫码支付收款 1001-扫码支付手续费付款
  /// 1002-扫码支付手续费收款 1101-退款付款 1102-退款收款
  final int? subTxType;

  // 资金流向 -1 是负
  final int? fundFlow;

  MSXPayTransactionModel({
    this.id,
    this.txId,
    this.txType,
    this.txTypeDescription,
    this.status,
    this.statusDescription,
    this.currency,
    this.amount,
    this.payerId,
    this.payerName,
    this.payeeId,
    this.payeeName,
    this.createTime,
    this.completeTime,
    this.recipientType,
    this.amountStr,
    this.recipient,
    this.channelCode,
    this.merchantStatus,
    this.merchantOrderNo,
    this.remark,
    this.subTxType,
    this.fundFlow,
    this.oderId,
  });

  factory MSXPayTransactionModel.fromJson(Map<String, dynamic> json) {
    return MSXPayTransactionModel(
      id: json['id'],
      txId: json['txId'],
      txType: json['txType'],
      txTypeDescription: json['txTypeDescription'],
      status: json['status'],
      statusDescription: json['statusDescription'],
      currency: json['currency'],
      amount: (json['amount'] as num?)?.toDouble(),
      amountStr: json['amountStr'],
      payerId: json['payerId'],
      payerName: json['payerName'],
      payeeId: json['payeeId'],
      payeeName: json['payeeName'],
      createTime: json['createTime'],
      completeTime: json['completeTime'] as int?,
      recipientType: json['recipientType'],
      recipient: json['recipient'],
      channelCode: json['channelCode'],
      merchantStatus: json['merchantStatus'] as int?,
      merchantOrderNo: json['merchantOrderNo'] as String?,
      remark: json['remark'] as String?,
      subTxType: json['subTxType'] as int?,
      fundFlow: json['fundFlow'] as int?,
      oderId: json['oderId'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'txId': txId,
      'txType': txType,
      'txTypeDescription': txTypeDescription,
      'status': status,
      'statusDescription': statusDescription,
      'currency': currency,
      'amount': amount,
      'amountStr': amountStr,
      'payerId': payerId,
      'payerName': payerName,
      'payeeId': payeeId,
      'payeeName': payeeName,
      'createTime': createTime,
      'recipientType': recipientType,
      'recipient': recipient,
      'channelCode': channelCode,
      'merchantStatus': merchantStatus,
      'merchantOrderNo': merchantOrderNo,
      'remark': remark,
      'subTxType': subTxType,
      'fundFlow': fundFlow,
      'oderId': oderId,
      'recipient': recipient,
      'channelCode': channelCode
    };
  }
}
