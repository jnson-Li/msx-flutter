class MSXPayKrwOrderInfoModel {
  final String? orderId;
  final String? bizId;
  final String? status;
  final String? crypto;
  final String? cryptoAmount;
  final String? fiat;
  final String? fiatAmount;
  final String? fee;
  final int? createTime;
  final int? completeTime;
  final int? expireTime;
  final String? channel;
  final String? paymentMethod;
  final String? fiatRate;
  final String? cryptoRate;
  final String? tradeType;
  final String? cryptoFiatRate;
  final MSXPayMethod? payMethod;
  final int? receiptStatus;

  MSXPayKrwOrderInfoModel({
    this.orderId,
    this.bizId,
    this.status,
    this.crypto,
    this.cryptoAmount,
    this.fiat,
    this.fiatAmount,
    this.fee,
    this.createTime,
    this.completeTime,
    this.expireTime,
    this.channel,
    this.paymentMethod,
    this.fiatRate,
    this.cryptoRate,
    this.tradeType,
    this.cryptoFiatRate,
    this.payMethod,
    this.receiptStatus,
  });

  factory MSXPayKrwOrderInfoModel.fromJson(Map<String, dynamic> json) {
    return MSXPayKrwOrderInfoModel(
      orderId: json['orderId'] as String?,
      bizId: json['bizId'] as String?,
      status: json['status'] as String?,
      crypto: json['crypto'] as String?,
      cryptoAmount: json['cryptoAmount']?.toString(),
      fiat: json['fiat'] as String?,
      fiatAmount: json['fiatAmount']?.toString(),
      fee: json['fee']?.toString(),
      createTime: json['createTime'] as int?,
      completeTime: json['completeTime'] as int?,
      expireTime: json['expireTime'] as int?,
      channel: json['channel'] as String?,
      paymentMethod: json['paymentMethod']?.toString(),
      fiatRate: json['fiatRate']?.toString(),
      cryptoRate: json['cryptoRate']?.toString(),
      tradeType: json['tradeType'] as String?,
      cryptoFiatRate: json['cryptoFiatRate']?.toString(),
      payMethod: json['payMethod'] != null
          ? MSXPayMethod.fromJson(json['payMethod'])
          : null,
      receiptStatus: json['receiptStatus'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'bizId': bizId,
      'status': status,
      'crypto': crypto,
      'cryptoAmount': cryptoAmount,
      'fiat': fiat,
      'fiatAmount': fiatAmount,
      'fee': fee,
      'createTime': createTime,
      'completeTime': completeTime,
      'expireTime': expireTime,
      'channel': channel,
      'paymentMethod': paymentMethod,
      'fiatRate': fiatRate,
      'cryptoRate': cryptoRate,
      'tradeType': tradeType,
      'cryptoFiatRate': cryptoFiatRate,
      'payMethod': payMethod?.toJson(),
      'receiptStatus': receiptStatus,
    };
  }
}

class MSXPayMethod {
  final String? type;
  final String? account;

  MSXPayMethod({
    this.type,
    this.account,
  });

  factory MSXPayMethod.fromJson(Map<String, dynamic> json) {
    return MSXPayMethod(
      type: json['type']?.toString(),
      account: json['account']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'account': account,
    };
  }
}
