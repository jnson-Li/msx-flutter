class MSXPayPaymentOrderModel {
  final String? orderNo;
  final int? txType;
  final double? amount;
  final String? currency;
  final String? state;
  final int? createTime;

  MSXPayPaymentOrderModel({
    this.orderNo,
    this.txType,
    this.amount,
    this.currency,
    this.state,
    this.createTime,
  });

  factory MSXPayPaymentOrderModel.fromJson(Map<String, dynamic> json) {
    return MSXPayPaymentOrderModel(
      orderNo: json['orderNo'] as String?,
      txType: json['txType'] as int?,
      amount: (json['amount'] is String)
          ? double.tryParse(json['amount'])
          : (json['amount']?.toDouble()),
      currency: json['currency'] as String?,
      state: json['state'] as String?,
      createTime: json['createTime'] as int?,
    );
  }

  Map<String, dynamic> toJson() => {
        'orderNo': orderNo,
        'txType': txType,
        'amount': amount,
        'currency': currency,
        'state': state,
        'createTime': createTime,
      };
}
