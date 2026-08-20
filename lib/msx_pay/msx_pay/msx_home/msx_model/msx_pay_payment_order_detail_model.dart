class MSXPayPaymentOrderDetailModel {
  final int? orderNo;
  final int? txType;
  final String? payerName;
  final String? payeeName;
  final String? amount;
  final String? fiat;
  final String? currency;
  final String? cryptoAmount;
  final String? crypto;
  final String? fee;
  final String? totalCost;
  final String? exchangeRate;
  final String? state;
  final int? completeTime;
  final int? createTime;

  MSXPayPaymentOrderDetailModel({
    this.orderNo,
    this.txType,
    this.payerName,
    this.payeeName,
    this.amount,
    this.fiat,
    this.currency,
    this.cryptoAmount,
    this.crypto,
    this.fee,
    this.totalCost,
    this.exchangeRate,
    this.state,
    this.completeTime,
    this.createTime,
  });

  factory MSXPayPaymentOrderDetailModel.fromJson(Map<String, dynamic> json) {
    return MSXPayPaymentOrderDetailModel(
      orderNo: json['orderNo'] as int?,
      txType: json['txType'] as int?,
      payerName: json['payerName'] as String?,
      payeeName: json['payeeName'] as String?,
      amount: json['amount']?.toString(),
      fiat: json['fiat'] as String?,
      currency: json['currency'] as String?,
      cryptoAmount: json['cryptoAmount']?.toString(),
      crypto: json['crypto'] as String?,
      fee: json['fee']?.toString(),
      totalCost: json['totalCost']?.toString(),
      exchangeRate: json['exchangeRate']?.toString(),
      state: json['state'] as String?,
      completeTime: json['completeTime'] as int?,
      createTime: json['createTime'] as int?,
    );
  }

  Map<String, dynamic> toJson() => {
        'orderNo': orderNo,
        'txType': txType,
        'payerName': payerName,
        'payeeName': payeeName,
        'amount': amount,
        'fiat': fiat,
        'currency': currency,
        'cryptoAmount': cryptoAmount,
        'crypto': crypto,
        'fee': fee,
        'totalCost': totalCost,
        'exchangeRate': exchangeRate,
        'state': state,
        'completeTime': completeTime,
        'createTime': createTime,
      };
}
