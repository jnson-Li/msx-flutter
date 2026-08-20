class MSXPayKrwBankInfoModel {
  String? bankName; // 银行名称（韩文）
  String? bankEnName; // 银行英文名称
  String? bankCode; // 银行编号

  MSXPayKrwBankInfoModel({
    this.bankName,
    this.bankEnName,
    this.bankCode,
  });

  factory MSXPayKrwBankInfoModel.fromJson(Map<String, dynamic> json) {
    return MSXPayKrwBankInfoModel(
      bankName: json['bankName'] as String?,
      bankEnName: json['bankEnName'] as String?,
      bankCode: json['bankCode'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'bankName': bankName,
      'bankEnName': bankEnName,
      'bankCode': bankCode,
    };
  }
}
