class MSXPayAeonQrModel {
  final String? codeId;
  final String? bankAccountName;
  final String? bankAccountNumber;
  String? currency;
  String? amount;
  final int? precisions;

  //法币最小最大输入额
  String? minimumAmount;
  String? maximumAmount;

  MSXPayAeonQrModel(
      {this.codeId,
      this.bankAccountName,
      this.bankAccountNumber,
      this.currency,
      this.amount,
      this.precisions,
      this.minimumAmount,
      this.maximumAmount});

  factory MSXPayAeonQrModel.fromJson(Map<String, dynamic> json) {
    return MSXPayAeonQrModel(
      codeId: json['codeId'] as String?,
      bankAccountName: json['bankAccountName'] as String?,
      bankAccountNumber: json['bankAccountNumber'] as String?,
      currency: json['currency'] as String?,
      amount: json['amount'] as String?,
      precisions: json['precisions'] as int?,
      minimumAmount: json['minimumAmount'] as String?,
      maximumAmount: json['maximumAmount'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        if (codeId != null) 'qrcodeId': codeId,
        if (bankAccountName != null) 'bankAccountName': bankAccountName,
        if (bankAccountNumber != null) 'bankAccountNumber': bankAccountNumber,
        if (currency != null) 'currency': currency,
        if (amount != null) 'amount': amount,
        if (precisions != null) 'precisions': precisions,
        if (minimumAmount != null) 'minimumAmount': minimumAmount,
        if (maximumAmount != null) 'maximumAmount': maximumAmount,
      };
}
