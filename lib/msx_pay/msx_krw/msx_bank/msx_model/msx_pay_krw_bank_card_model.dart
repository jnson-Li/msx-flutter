class MSXPayKrwBankCardModel {
  final int? id;
  final String? cardNumber;
  final String? formattedCardNumber;
  final String? bankName;
  final String? bankCode;
  final int? status;
  final String? currency;
  final String? channelCode;
  final int? createTime;
  final int? updateTime;
  final MSXExtraFields? extraFields;

  MSXPayKrwBankCardModel({
    this.id,
    this.cardNumber,
    this.formattedCardNumber,
    this.bankName,
    this.bankCode,
    this.status,
    this.currency,
    this.channelCode,
    this.createTime,
    this.updateTime,
    this.extraFields,
  });

  factory MSXPayKrwBankCardModel.fromJson(Map<String, dynamic> json) {
    return MSXPayKrwBankCardModel(
      id: json['id'],
      cardNumber: json['cardNumber'],
      formattedCardNumber: json['formattedCardNumber'],
      bankName: json['bankName'],
      bankCode: json['bankCode'],
      status: json['status'],
      currency: json['currency'],
      channelCode: json['channelCode'],
      createTime: json['createTime'],
      updateTime: json['updateTime'],
      extraFields: json['extraFields'] != null
          ? MSXExtraFields.fromJson(json['extraFields'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'cardNumber': cardNumber,
      'formattedCardNumber': formattedCardNumber,
      'bankName': bankName,
      'bankCode': bankCode,
      'status': status,
      'currency': currency,
      'channelCode': channelCode,
      'createTime': createTime,
      'updateTime': updateTime,
      'extraFields': extraFields?.toJson(),
    };
  }
}

class MSXExtraFields {
  final String? accountId;
  final String? walletId;
  final int? activatedAt;

  MSXExtraFields({
    this.accountId,
    this.walletId,
    this.activatedAt,
  });

  factory MSXExtraFields.fromJson(Map<String, dynamic> json) {
    return MSXExtraFields(
      accountId: json['accountId'],
      walletId: json['walletId'],
      activatedAt: json['activatedAt'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'accountId': accountId,
      'walletId': walletId,
      'activatedAt': activatedAt,
    };
  }
}
