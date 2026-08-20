/// cryptoAmount : "1.375162"
/// exchangeRate : "1454.374518"
/// fee : "60.00"
/// paymentCurrency : "KRW"
/// paymentAmount : "2000"

class MSXPayKrwModel {
  MSXPayKrwModel({
      this.cryptoAmount, 
      this.exchangeRate, 
      this.fee, 
      this.paymentCurrency, 
      this.paymentAmount,});

  MSXPayKrwModel.fromJson(dynamic json) {
    cryptoAmount = json['cryptoAmount'];
    exchangeRate = json['exchangeRate'];
    fee = json['fee'];
    paymentCurrency = json['paymentCurrency'];
    paymentAmount = json['paymentAmount'];
    expireTime=json['expireTime'];
  }
  int? expireTime;
  String? cryptoAmount;
  String? exchangeRate;
  String? fee;
  String? paymentCurrency;
  String? paymentAmount;
MSXPayKrwModel copyWith({  String? cryptoAmount,
  String? exchangeRate,
  String? fee,
  String? paymentCurrency,
  String? paymentAmount,
}) => MSXPayKrwModel(  cryptoAmount: cryptoAmount ?? this.cryptoAmount,
  exchangeRate: exchangeRate ?? this.exchangeRate,
  fee: fee ?? this.fee,
  paymentCurrency: paymentCurrency ?? this.paymentCurrency,
  paymentAmount: paymentAmount ?? this.paymentAmount,
);
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['cryptoAmount'] = cryptoAmount;
    map['exchangeRate'] = exchangeRate;
    map['fee'] = fee;
    map['paymentCurrency'] = paymentCurrency;
    map['paymentAmount'] = paymentAmount;
    map['expireTime']=expireTime;
    return map;
  }

}

class MSXKrwPaymentModel{
  String? channel;
  String? fiat;
  String? crypto;
  String? fiatAmount;
  String? channelInfo;

  MSXKrwPaymentModel(this.channel, this.fiat, this.crypto, this.fiatAmount,{this.channelInfo});

  @override
  String toString() {
    return 'MSXKrwPaymentModel{channel: $channel, fiat: $fiat, crypto: $crypto, fiatAmount: $fiatAmount}';
  }
}


class MSXCreateOrder {
  MSXCreateOrder(
      {this.orderNo, this.txId, this.id, this.createStatus, this.paymentUrl});

  MSXCreateOrder.fromJson(dynamic json) {
    orderNo = json['orderNo'];
    txId = json['txId'];
    id = json['id'];
    createStatus = json['createStatus'];
    paymentUrl = json['paymentUrl'];
  }

  String? orderNo;
  String? txId;
  int? id;
  int? createStatus;
  String? paymentUrl;

  MSXCreateOrder copyWith({
    String? orderNo,
    String? txId,
    int? id,
    int? createStatus,
  }) =>
      MSXCreateOrder(
        orderNo: orderNo ?? this.orderNo,
        txId: txId ?? this.txId,
        id: id ?? this.id,
        createStatus: createStatus ?? this.createStatus,
      );

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['orderNo'] = orderNo;
    map['txId'] = txId;
    map['id'] = id;
    map['createStatus'] = createStatus;
    map['paymentUrl'] = paymentUrl;
    return map;
  }

}


class MSXKrwOrderDetail {
  MSXKrwOrderDetail({
    this.fiatRate,
    this.orderId,
    this.channel,
    this.crypto,
    this.cryptoAmount,
    this.expireTime,
    this.createTime,
    this.fiatAmount,
    this.payMethod,
    this.bizId,
    this.fiat,
    this.tradeType,
    this.status,});

  MSXKrwOrderDetail.fromJson(dynamic json) {
    fiatRate = json['fiatRate'];
    orderId = json['orderId'];
    channel = json['channel'];
    crypto = json['crypto'];
    cryptoAmount=json['cryptoAmount'];
    expireTime = json['expireTime'];
    createTime = json['createTime'];
    fiatAmount = json['fiatAmount'];
    payMethod = MSXPayMethod.fromJson(json['payMethod']);
    bizId = json['bizId'];
    fiat = json['fiat'];
    tradeType = json['tradeType'];
    status = json['status'];
  }
  String? fiatRate;
  String? orderId;
  String? channel;
  String? crypto;
  String? cryptoAmount;
  int? expireTime;
  int? createTime;
  String? fiatAmount;
  MSXPayMethod? payMethod;
  String? bizId;
  String? fiat;
  String? tradeType;
  String? status;
  MSXKrwOrderDetail copyWith({  String? fiatRate,
    String? orderId,
    String? channel,
    String? crypto,
    String? cryptoAmount,
    int? expireTime,
    int? createTime,
    String? fiatAmount,
    MSXPayMethod? payMethod,
    String? bizId,
    String? fiat,
    String? tradeType,
    String? status,
  }) => MSXKrwOrderDetail(  fiatRate: fiatRate ?? this.fiatRate,
    orderId: orderId ?? this.orderId,
    channel: channel ?? this.channel,
    crypto: crypto ?? this.crypto,
    cryptoAmount:cryptoAmount??this.cryptoAmount,
    expireTime: expireTime ?? this.expireTime,
    createTime: createTime ?? this.createTime,
    fiatAmount: fiatAmount ?? this.fiatAmount,
    payMethod: payMethod ?? this.payMethod,
    bizId: bizId ?? this.bizId,
    fiat: fiat ?? this.fiat,
    tradeType: tradeType ?? this.tradeType,
    status: status ?? this.status,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['fiatRate'] = fiatRate;
    map['orderId'] = orderId;
    map['channel'] = channel;
    map['crypto'] = crypto;
    map['cryptoAmount']=cryptoAmount;
    map['expireTime'] = expireTime;
    map['createTime'] = createTime;
    map['fiatAmount'] = fiatAmount;
    map['payMethod'] = payMethod;
    map['bizId'] = bizId;
    map['fiat'] = fiat;
    map['tradeType'] = tradeType;
    map['status'] = status;
    return map;
  }

}

class MSXPayMethod {
  final String? name;
  final String? type;
  final String? account;

  MSXPayMethod({
    this.name,
    this.type,
    this.account,
  });

  factory MSXPayMethod.fromJson(Map<String, dynamic> json) {
    return MSXPayMethod(
      name: json['name'],
      type: json['type'],
      account: json['account'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'type': type,
      'account': account,
    };
  }
}