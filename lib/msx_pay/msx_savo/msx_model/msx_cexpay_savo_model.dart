import 'package:decimal/decimal.dart';
class MSXSavoModel {
  ///0 fiat 1 crypto
  String? id;
  String? title;
  String? inputHint;
  String? icon;
  String? currency;
  String? colorCode;
  String? value;
  Decimal? lowLimit;
  Decimal? upLimit;
  bool? showFiatError;
  int? precision;
  bool? isShowAvailable;
  String? avaiableAmount;
  MSXSavoModel(this.id, this.title, this.inputHint, this.icon, this.currency,this.colorCode,this.value,this.precision,{this.isShowAvailable,this.avaiableAmount});

  void setInputHint(String? inputHint){
    this.inputHint=inputHint;
  }
  void setLimit(Decimal? lowLimit,Decimal? upLimit){
    this.lowLimit=lowLimit;
    this.upLimit=upLimit;
  }

  @override
  String toString() {
    return 'MSXSavoModel{id: $id, title: $title, inputHint: $inputHint, icon: $icon, currency: $currency, colorCode: $colorCode, value: $value}';
  }
}


class MSXSavoChannels {
  MSXSavoChannels({
    this.channel,
    this.icon,
    this.channelId,
    this.upLimit,
    this.lowLimit,
    this.cryptoFiatRate,
    this.channelCode,
  });

  MSXSavoChannels.fromJson(dynamic json) {
    channel = json['channel'];
    icon = json['icon'];
    channelId = json['channelId'];
    upLimit = json['upLimit'];
    lowLimit = json['lowLimit'];
    cryptoFiatRate=json['cryptoFiatRate'];
    channelCode=json['channelCode'];
  }
  String? channel;
  String? icon;
  int? channelId;
  String? upLimit;
  String? lowLimit;
  String? cryptoFiatRate;
  String? channelCode;
  MSXSavoChannels copyWith({  String? channel,
    String? icon,
    int? channelId,
    String? upLimit,
    String? lowLimit,
    String? cryptoFiatRate,
    String? channelCode,
  }) => MSXSavoChannels(  channel: channel ?? this.channel,
    icon: icon ?? this.icon,
    channelId: channelId ?? this.channelId,
      upLimit:upLimit??this.upLimit,
      lowLimit:lowLimit??this.lowLimit,
      cryptoFiatRate:cryptoFiatRate??this.cryptoFiatRate,
      channelCode:channelCode??this.channelCode,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['channel'] = channel;
    map['icon'] = icon;
    map['channelId'] = channelId;
    map['upLimit']=upLimit;
    map['lowLimit']=lowLimit;
    map['cryptoFiatRate']=cryptoFiatRate;
    map['channelCode']=channelCode;
    return map;
  }

}


class MSXSavoCrypto {
  MSXSavoCrypto({
    this.symbol,
    this.currency,
    this.precision,

  });

  MSXSavoCrypto.fromJson(dynamic json) {
    symbol = json['symbol'];
    currency = json['currency'];
    precision=json['precision'];
  }
  String? symbol;
  String? currency;
  String? colorCode;
  String? iconUrl;
  int? precision;
   MSXSavoCrypto copyWith({  String? symbol,
    String? currency,
  }) => MSXSavoCrypto(  symbol: symbol ?? this.symbol,
    currency: currency ?? this.currency,
       precision:precision??this.precision,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['symbol'] = symbol;
    map['currency'] = currency;
    map['precision']=precision;
    return map;
  }
}


class MSXSavoPayLimit {
  MSXSavoPayLimit({
    this.cryptoAmount,
    this.exchangeRate,
    this.fee,
    this.paymentCurrency,
    this.paymentAmount,});

  MSXSavoPayLimit.fromJson(dynamic json) {
    cryptoAmount = json['cryptoAmount'];
    exchangeRate = json['exchangeRate'];
    fee = json['fee'];
    paymentCurrency = json['paymentCurrency'];
    paymentAmount = json['paymentAmount'];
  }
  String? cryptoAmount;
  String? exchangeRate;
  String? fee;
  String? paymentCurrency;
  String? paymentAmount;
  MSXSavoPayLimit copyWith({  String? cryptoAmount,
    String? exchangeRate,
    String? fee,
    String? paymentCurrency,
    String? paymentAmount,
  }) => MSXSavoPayLimit(  cryptoAmount: cryptoAmount ?? this.cryptoAmount,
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
    return map;
  }

}

class MSXSavoBindBankCard {
  MSXSavoBindBankCard({
    this.url,});

  MSXSavoBindBankCard.fromJson(dynamic json) {
    url = json['url'];
  }
  String? url;
  MSXSavoBindBankCard copyWith({  String? url,
  }) => MSXSavoBindBankCard(  url: url ?? this.url,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['url'] = url;
    return map;
  }

}



class MSXSavoBankCard {
  MSXSavoBankCard({
    this.id,
    this.cardNum,
    this.cardStatus,
    this.currency,
    this.currentUse,
    this.cardFunding,
    this.cardBrand,});

  @override
  String toString() {
    return 'MSXSavoBankCard{id: $id, cardNum: $cardNum, cardStatus: $cardStatus, currency: $currency, currentUse: $currentUse, cardFunding: $cardFunding, cardBrand: $cardBrand}';
  }

  MSXSavoBankCard.fromJson(dynamic json) {
    id = json['id'];
    cardNum = json['cardNum'];
    cardStatus = json['cardStatus'];
    currency = json['currency'];
    currentUse = json['currentUse'];
    cardFunding = json['cardFunding'];
    cardBrand = json['cardBrand'];
  }
  int? id;
  String? cardNum;
  int? cardStatus;
  String? currency;
  int? currentUse;
  String? cardFunding;
  String? cardBrand;
  MSXSavoBankCard copyWith({ int? id,
    String? cardNum,
    int? cardStatus,
    String? currency,
    int? currentUse,
    String? cardFunding,
    String? cardBrand,
  }) => MSXSavoBankCard(  id: id ?? this.id,
    cardNum: cardNum ?? this.cardNum,
    cardStatus: cardStatus ?? this.cardStatus,
    currency: currency ?? this.currency,
    currentUse: currentUse ?? this.currentUse,
    cardFunding: cardFunding ?? this.cardFunding,
    cardBrand: cardBrand ?? this.cardBrand,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['id'] = id;
    map['cardNum'] = cardNum;
    map['cardStatus'] = cardStatus;
    map['currency'] = currency;
    map['currentUse'] = currentUse;
    map['cardFunding'] = cardFunding;
    map['cardBrand'] = cardBrand;
    return map;
  }

}


class MSXSavoCreateOrder {
  MSXSavoCreateOrder({
    this.id,
    this.txId,
    this.orderNo,
    this.paymentUrl,
    this.expireTime,
    this.createStatus,
  });

  MSXSavoCreateOrder.fromJson(dynamic json) {
    createStatus=json['createStatus'];
    id = json['id'];
    txId = json['txId'];
    orderNo = json['orderNo'];
    paymentUrl = json['paymentUrl'];
    expireTime = json['expireTime'];
  }
  int? id;
  String? txId;
  String? orderNo;
  String? paymentUrl;
  int? expireTime;
  int? createStatus;
  MSXSavoCreateOrder copyWith({  int? id,
    String? txId,
    String? orderNo,
    String? paymentUrl,
    int? expireTime,
    int? createStatus,

  }) => MSXSavoCreateOrder(  id: id ?? this.id,
    txId: txId ?? this.txId,
    orderNo: orderNo ?? this.orderNo,
    paymentUrl: paymentUrl ?? this.paymentUrl,
    expireTime: expireTime ?? this.expireTime,
    createStatus:createStatus??this.createStatus,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['id'] = id;
    map['txId'] = txId;
    map['orderNo'] = orderNo;
    map['paymentUrl'] = paymentUrl;
    map['expireTime'] = expireTime;
    map['createStatus']=createStatus;
    return map;
  }

}