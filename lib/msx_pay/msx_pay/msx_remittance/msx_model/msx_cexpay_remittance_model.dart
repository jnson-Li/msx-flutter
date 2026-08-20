import 'dart:convert';

class MSXRemittanceModel {
  MSXRemittanceModel({
    this.id,
    this.lastName,
    this.firstName,
    this.accountNumber,
    this.city,
    this.address,
    this.countryCode,
    this.bankCode,
    this.channelId,
    this.type,
    this.cardBrand,
    this.fiat,
    this.defaulted,
    this.cardNum,
    this.certificateNum,
    this.birthDay,
    this.currency,
  });

  MSXRemittanceModel.fromJson(dynamic json) {
    id = json['id'];
    lastName = json['lastName'];
    firstName = json['firstName'];
    accountNumber = json['accountNumber'];
    city = json['city'];
    address = json['address'];
    countryCode = json['countryCode'];
    bankCode = json['bankCode'];
    channelId = json['channelId'];
    type = json['type'];
    cardBrand = json['cardBrand'];
    fiat = json['fiat'];
    defaulted = json['defaulted'];
    cardNum = json['cardNum'];
    certificateNum = json['certificateNum'];
    birthDay = json['birthDay'];
    currency = json['currency'];
  }

  int? id;
  String? lastName;
  String? firstName;
  String? accountNumber;
  String? city;
  String? address;
  String? countryCode;
  String? bankCode;
  int? channelId;
  String? type;
  String? cardBrand;
  String? fiat;
  bool? defaulted;
  String? cardNum;
  String? certificateNum;
  String? birthDay;
  String? currency;

  MSXRemittanceModel copyWith({
    int? id,
    String? lastName,
    String? firstName,
    String? accountNumber,
    String? city,
    String? address,
    String? countryCode,
    String? bankCode,
    int? channelId,
    String? type,
    String? cardBrand,
    String? fiat,
    bool? defaulted,
    String? cardNum,
    String? certificateNum,
    String? birthDay,
    String? currency,
  }) =>
      MSXRemittanceModel(
        id: id ?? this.id,
        lastName: lastName ?? this.lastName,
        firstName: firstName ?? this.firstName,
        accountNumber: accountNumber ?? this.accountNumber,
        city: city ?? this.city,
        address: address ?? this.address,
        countryCode: countryCode ?? this.countryCode,
        bankCode: bankCode ?? this.bankCode,
        channelId: channelId ?? this.channelId,
        type: type ?? this.type,
        cardBrand: cardBrand ?? this.cardBrand,
        fiat: fiat ?? this.fiat,
        defaulted: defaulted ?? this.defaulted,
        cardNum: cardNum ?? this.cardNum,
        certificateNum: certificateNum ?? this.certificateNum,
        birthDay: birthDay ?? this.birthDay,
        currency: currency ?? this.currency,
      );

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['id'] = id;
    map['lastName'] = lastName;
    map['firstName'] = firstName;
    map['accountNumber'] = accountNumber;
    map['city'] = city;
    map['address'] = address;
    map['countryCode'] = countryCode;
    map['bankCode'] = bankCode;
    map['channelId'] = channelId;
    map['type'] = type;
    map['cardBrand'] = cardBrand;
    map['fiat'] = fiat;
    map['defaulted'] = defaulted;
    map['cardNum'] = cardNum;
    map['certificateNum'] = certificateNum;
    map['birthDay'] = birthDay;
    map['currency'] = currency;
    return map;
  }

  @override
  String toString() {
    return 'MSXRemittanceModel{id: $id, lastName: $lastName, firstName: $firstName, accountNumber: $accountNumber, city: $city, address: $address, countryCode: $countryCode, bankCode: $bankCode, channelId: $channelId, type: $type, cardBrand: $cardBrand, fiat: $fiat, defaulted: $defaulted, cardNum: $cardNum, currency: $currency}';
  }
}

class MSXQuoteSell {
  MSXQuoteSell({
    this.fee,
    this.paymentAmount,
    this.paymentCurrency,
    this.cryptoAmount,
    this.fiatAmount,
    this.exchangeRate,
  });

  MSXQuoteSell.fromJson(dynamic json) {
    fee = json['fee'];
    paymentAmount = json['paymentAmount'];
    paymentCurrency = json['paymentCurrency'];
    cryptoAmount = json['cryptoAmount'];
    fiatAmount = json['fiatAmount'];
    exchangeRate = json['exchangeRate'];
  }

  String? fee;
  String? paymentAmount;
  String? paymentCurrency;
  String? cryptoAmount;
  String? fiatAmount;
  String? exchangeRate;

  MSXQuoteSell copyWith({
    String? fee,
    String? paymentAmount,
    String? paymentCurrency,
    String? cryptoAmount,
    String? fiatAmount,
    String? exchangeRate,
  }) =>
      MSXQuoteSell(
        fee: fee ?? this.fee,
        paymentAmount: paymentAmount ?? this.paymentAmount,
        paymentCurrency: paymentCurrency ?? this.paymentCurrency,
        cryptoAmount: cryptoAmount ?? this.cryptoAmount,
        fiatAmount: fiatAmount ?? this.fiatAmount,
        exchangeRate: exchangeRate ?? this.exchangeRate,
      );

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['fee'] = fee;
    map['paymentAmount'] = paymentAmount;
    map['paymentCurrency'] = paymentCurrency;
    map['cryptoAmount'] = cryptoAmount;
    map['fiatAmount'] = fiatAmount;
    map['exchangeRate'] = exchangeRate;
    return map;
  }
}

class MSXCreateSell {
  MSXCreateSell({
    this.id,
    this.txId,
    this.orderNo,
    this.paymentUrl,
    this.expireTime,
    this.createStatus,
    this.channelId,
  });

  MSXCreateSell.fromJson(dynamic json) {
    id = json['id'];
    txId = json['txId'];
    orderNo = json['orderNo'];
    paymentUrl = json['paymentUrl'];
    expireTime = json['expireTime'];
    createStatus = json['createStatus'];
    channelId = json['channelId'];
  }

  int? id;
  String? txId;
  String? orderNo;
  String? paymentUrl;
  int? expireTime;
  int? createStatus;
  int? channelId;

  MSXCreateSell copyWith({
    int? id,
    String? txId,
    String? orderNo,
    String? paymentUrl,
    int? expireTime,
    int? createStatus,
    int? channelId,
  }) =>
      MSXCreateSell(
        id: id ?? this.id,
        txId: txId ?? this.txId,
        orderNo: orderNo ?? this.orderNo,
        paymentUrl: paymentUrl ?? this.paymentUrl,
        expireTime: expireTime ?? this.expireTime,
        createStatus: createStatus ?? this.createStatus,
        channelId: channelId ?? this.channelId,
      );

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['id'] = id;
    map['txId'] = txId;
    map['orderNo'] = orderNo;
    map['paymentUrl'] = paymentUrl;
    map['expireTime'] = expireTime;
    map['createStatus'] = createStatus;
    map['channelId'] = channelId;
    return map;
  }
}

class MSXRemittanceOrderDetail {
  MSXRemittanceOrderDetail(
      {this.orderId,
      this.channel,
      this.crypto,
      this.expireTime,
      this.cryptoAmount,
      this.createTime,
      this.fiatAmount,
      this.payMethod,
      this.bizId,
      this.fiat,
      this.tradeType,
      this.status,
      this.fee,
      this.completeTime,
      this.cryptoFiatRate});

  MSXRemittanceOrderDetail.fromJson(dynamic json) {
    orderId = json['orderId'];
    channel = json['channel'];
    crypto = json['crypto'];
    expireTime = json['expireTime'];
    cryptoAmount = json['cryptoAmount'];
    createTime = json['createTime'];
    fiatAmount = json['fiatAmount'];
    payMethod = json['payMethod'] != null
        ? MSXPayMethod.fromJson(json['payMethod'])
        : null;
    bizId = json['bizId'];
    fiat = json['fiat'];
    tradeType = json['tradeType'];
    status = json['status'];
    cryptoFiatRate = json['cryptoFiatRate'];
    completeTime = json['completeTime'];
    fee = json['fee'];
  }

  String? orderId;
  String? channel;
  String? crypto;
  num? expireTime;
  String? cryptoAmount;
  int? createTime;
  String? fiatAmount;
  MSXPayMethod? payMethod;
  String? bizId;
  String? fiat;
  String? tradeType;
  String? status;
  String? cryptoFiatRate;
  int? completeTime;
  String? fee;

  MSXRemittanceOrderDetail copyWith({
    String? orderId,
    String? channel,
    String? crypto,
    int? expireTime,
    String? cryptoAmount,
    int? createTime,
    String? fiatAmount,
    MSXPayMethod? payMethod,
    String? bizId,
    String? fiat,
    String? tradeType,
    String? status,
    String? cryptoFiatRate,
    int? completeTime,
    String? fee,
  }) =>
      MSXRemittanceOrderDetail(
        orderId: orderId ?? this.orderId,
        channel: channel ?? this.channel,
        crypto: crypto ?? this.crypto,
        expireTime: expireTime ?? this.expireTime,
        cryptoAmount: cryptoAmount ?? this.cryptoAmount,
        createTime: createTime ?? this.createTime,
        fiatAmount: fiatAmount ?? this.fiatAmount,
        payMethod: payMethod ?? this.payMethod,
        bizId: bizId ?? this.bizId,
        fiat: fiat ?? this.fiat,
        tradeType: tradeType ?? this.tradeType,
        status: status ?? this.status,
        cryptoFiatRate: cryptoFiatRate ?? this.cryptoFiatRate,
        completeTime: completeTime ?? this.completeTime,
        fee: fee ?? this.fee,
      );

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['orderId'] = orderId;
    map['channel'] = channel;
    map['crypto'] = crypto;
    map['expireTime'] = expireTime;
    map['cryptoAmount'] = cryptoAmount;
    map['createTime'] = createTime;
    map['fiatAmount'] = fiatAmount;
    if (payMethod != null) {
      map['payMethod'] = payMethod?.toJson();
    }
    map['bizId'] = bizId;
    map['fiat'] = fiat;
    map['tradeType'] = tradeType;
    map['status'] = status;
    map['cryptoFiatRate'] = cryptoFiatRate;
    map['completeTime'] = completeTime;
    map['fee'] = fee;
    return map;
  }
}

/// type : "bank_account"
/// account : "6217213602025362023"

class MSXPayMethod {
  MSXPayMethod({
    this.type,
    this.account,
    this.typeName,
  });

  MSXPayMethod.fromJson(dynamic json) {
    type = json['type'];
    account = json['account'];
    typeName = json['typeName'];
  }

  String? type;
  String? account;
  String? typeName;

  MSXPayMethod copyWith({
    String? type,
    String? account,
    String? typeName,
  }) =>
      MSXPayMethod(
        type: type ?? this.type,
        account: account ?? this.account,
        typeName: typeName ?? this.typeName,
      );

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['type'] = type;
    map['account'] = account;
    map['typeName'] = typeName;
    return map;
  }
}

class MSXPaymentType {
  MSXPaymentType({
    this.type,
    this.logo,
    this.country,
    this.channelId,
    this.regexMap,
  });

  MSXPaymentType.fromJson(dynamic json) {
    type = json['type'];
    logo = json['logo'];
    country = json['country'];
    channelId = json['channelId'];
    regexMap=json['regexMap']!=null?json['regexMap']:null;
  }

  String? type;
  String? logo;
  String? country;
  int? channelId;
  Map<String,dynamic>? regexMap;

  MSXPaymentType copyWith({
    String? type,
    String? logo,
    String? country,
    int? channelId,
    Map<String,String>? regexMap,
  }) =>
      MSXPaymentType(
        type: type ?? this.type,
        logo: logo ?? this.logo,
        country: country ?? this.country,
        channelId: channelId ?? this.channelId,
        regexMap:regexMap??this.regexMap,
      );

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['type'] = type;
    map['logo'] = logo;
    map['country'] = country;
    map['channelId'] = channelId;
    return map;
  }
}
